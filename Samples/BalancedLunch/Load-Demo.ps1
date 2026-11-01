param([string]$ConnectionString = '', [string]$BaseUrl = 'http://localhost:62441')
$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
if (-not $ConnectionString) {
    [xml]$config = Get-Content (Join-Path $projectRoot 'Web.config') -Raw
    $ConnectionString = ($config.configuration.connectionStrings.add | Where-Object name -eq 'LearningHubDB').connectionString
}
$demo = Get-Content (Join-Path $PSScriptRoot 'lesson.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$connection = [System.Data.SqlClient.SqlConnection]::new($ConnectionString)
$connection.Open()
$transaction = $null
$createdFiles = [System.Collections.Generic.List[string]]::new()
$committed = $false
function Run-Sql([string]$sql, [hashtable]$values = @{}) {
    $command = $connection.CreateCommand()
    try {
        $command.CommandText = $sql
        if ($transaction) { $command.Transaction = $transaction }
        foreach ($key in $values.Keys) {
            $value = $values[$key]
            if ($null -eq $value) { $value = [DBNull]::Value }
            $null = $command.Parameters.AddWithValue('@' + $key, $value)
        }
        return $command.ExecuteScalar()
    } finally { $command.Dispose() }
}
try {
    $ready = Run-Sql "SELECT CASE WHEN OBJECT_ID('dbo.LessonBlocks','U') IS NOT NULL AND COL_LENGTH('dbo.LessonMedia','FilePath') IS NOT NULL AND COL_LENGTH('dbo.Questions','QuestionType') IS NOT NULL THEN 1 ELSE 0 END"
    if ($ready -ne 1) { throw 'Run the lesson sections, media files, blocks, and quiz question type migrations first. See Docs/Admin-Lesson-Guide.md and Docs/Admin-Quiz-Guide.md.' }
    $transaction = $connection.BeginTransaction()
    $lessonId = Run-Sql 'SELECT TOP 1 ResourceID FROM LearningResources WITH(UPDLOCK,HOLDLOCK) WHERE Title=@Title ORDER BY ResourceID' @{Title=$demo.Title}
    if ($null -eq $lessonId) {
        $adminId = Run-Sql "SELECT TOP 1 UserID FROM Users WHERE Role=N'Admin' ORDER BY UserID"
        if ($null -eq $adminId) { throw 'Create an Admin account before loading the sample.' }
        $categoryId = Run-Sql 'SELECT TOP 1 CategoryID FROM Categories WITH(UPDLOCK,HOLDLOCK) WHERE CategoryName=@Name ORDER BY CategoryID' @{Name=$demo.Category}
        if ($null -eq $categoryId) {
            $categoryId = Run-Sql 'INSERT INTO Categories(CategoryName) OUTPUT INSERTED.CategoryID VALUES(@Name)' @{Name=$demo.Category}
        }
        $lessonId = Run-Sql 'INSERT INTO LearningResources(Title,Description,CategoryID,CreatedBy) OUTPUT INSERTED.ResourceID VALUES(@Title,@Intro,@Category,@Admin)' @{Title=$demo.Title;Intro=$demo.Introduction;Category=$categoryId;Admin=$adminId}
        $mediaFolder = Join-Path $projectRoot 'App_Data/LessonMedia'
        $null = New-Item -ItemType Directory -Path $mediaFolder -Force
        for ($sectionIndex=0; $sectionIndex -lt $demo.Sections.Count; $sectionIndex++) {
            $section = $demo.Sections[$sectionIndex]
            $body = ($section.Blocks | Where-Object Type -eq 'text' | ForEach-Object Text) -join "`n`n"
            $sectionId = Run-Sql 'INSERT INTO LessonSections(ResourceID,SortOrder,Title,Body) OUTPUT INSERTED.SectionID VALUES(@Lesson,@Order,@Title,@Body)' @{Lesson=$lessonId;Order=$sectionIndex+1;Title=$section.Title;Body=$body}
            for ($blockIndex=0; $blockIndex -lt $section.Blocks.Count; $blockIndex++) {
                $block = $section.Blocks[$blockIndex]
                $mediaId = $null
                if ($block.Type -ne 'text') {
                    $source = Join-Path $PSScriptRoot ('assets/' + $block.Asset)
                    $hash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash.ToLowerInvariant()
                    $storedName = $hash.Substring(0,32) + [System.IO.Path]::GetExtension($source)
                    $destination = Join-Path $mediaFolder $storedName
                    if (-not (Test-Path -LiteralPath $destination)) {
                        $createdFiles.Add($destination)
                        Copy-Item -LiteralPath $source -Destination $destination
                    } elseif ((Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash.ToLowerInvariant() -ne $hash) {
                        throw "A media file conflicts with the demo asset: $storedName"
                    }
                    $contentType = if ($block.Type -eq 'image') {'image/png'} else {'video/mp4'}
                    $mediaId = Run-Sql 'INSERT INTO LessonMedia(SectionID,ContentType,FileName,FilePath) OUTPUT INSERTED.MediaID VALUES(@Section,@Type,@Name,@Path)' @{Section=$sectionId;Type=$contentType;Name=$block.Asset;Path=$storedName}
                }
                $null = Run-Sql 'INSERT INTO LessonBlocks(SectionID,SortOrder,BlockType,Body,MediaID) VALUES(@Section,@Order,@Type,@Body,@Media)' @{Section=$sectionId;Order=$blockIndex+1;Type=$block.Type;Body=$block.Text;Media=$mediaId}
            }
        }
        $quizId = Run-Sql 'INSERT INTO Assessments(ResourceID,Title) OUTPUT INSERTED.AssessmentID VALUES(@Lesson,@Title)' @{Lesson=$lessonId;Title=$demo.QuizTitle}
        for ($index=0; $index -lt $demo.Questions.Count; $index++) {
            $question = $demo.Questions[$index]
            $options = if ($question.Type -eq 'MultipleChoice') { ConvertTo-Json -InputObject @($question.Options) -Compress } else { $null }
            $null = Run-Sql 'INSERT INTO Questions(AssessmentID,QuestionText,CorrectAnswer,QuestionType,OptionsJson,SortOrder) VALUES(@Quiz,@Text,@Answer,@Type,@Options,@Order)' @{Quiz=$quizId;Text=$question.Text;Answer=$question.Answer;Type=$question.Type;Options=$options;Order=$index+1}
        }
        Write-Output 'Created the demo lesson, ordered content blocks, media references and five-question quiz.'
    } else {
        $quizId = Run-Sql 'SELECT AssessmentID FROM Assessments WHERE ResourceID=@Lesson AND IsDeleted=0' @{Lesson=$lessonId}
        Write-Output 'Demo already exists. Existing content and edits were preserved.'
    }
    $transaction.Commit()
    $committed = $true
    Write-Output "Lesson ID: $lessonId; Quiz ID: $quizId"
    Write-Output "Student: $BaseUrl/Students/LessonViewer.aspx?LessonID=$lessonId"
    Write-Output "Admin: $BaseUrl/Admin/AddLesson.aspx?id=$lessonId"
    Write-Output "Quiz: $BaseUrl/Students/Quiz.aspx?QuizID=$quizId"
} finally {
    if ($transaction) { $transaction.Dispose() }
    $connection.Dispose()
    if (-not $committed) {
        foreach ($file in $createdFiles) {
            # Only exact files created inside the checked media folder are removed.
            Remove-Item -LiteralPath $file -ErrorAction SilentlyContinue
        }
    }
}
