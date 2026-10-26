param([string]$BaseUrl='http://localhost:62441',
    [string]$EmailPickupDirectory = $env:LEARNINGHUB_EMAIL_PICKUP_DIRECTORY,
    [string]$DatabaseConnectionString = 'Data Source=(localdb)\MSSQLLocalDB;Initial Catalog=WAPP_G4;Integrated Security=True')
$ErrorActionPreference='Stop'
$source=Get-Content "$PSScriptRoot/Test-LessonSections.ps1" -Raw
$start=$source.IndexOf('$ErrorActionPreference')
$end=$source.IndexOf("`ntry {")
Invoke-Expression ($source.Substring($start,$end-$start).Replace('$PSScriptRoot', $PSScriptRoot))
try {
    $null = Complete-Login $admin 'admin.test@learninghub.local' 'AdminTest!2026' '/Admin/Dashboard.aspx'
    $null = Complete-Login $student 'student.test@learninghub.local' 'StudentTest!2026' '/Students/Dashboard.aspx'
    $title='Block editor test '+[Guid]::NewGuid().ToString('N')
    $values=@{
        'ctl00$MainContent$txtTitle'=$title
        'ctl00$MainContent$txtSummary'=''
        'ctl00$MainContent$ddlCategory'=[string](Query 'SELECT TOP 1 CategoryID FROM Categories')
        'ctl00$MainContent$btnSave'='Save lesson'
        sectionOrder='0';sectionTitle_0='Mixed content';blockOrder_0='0,1,2'
        blockType_0_0='text';blockText_0_0='First ordered paragraph'
        blockType_0_1='image';blockType_0_2='text';blockText_0_2='Last ordered paragraph'
    }
    Check ([int](Save-Lesson '/Admin/AddLesson.aspx' $values $true 'blockFile_0_1').StatusCode -eq 302) 'Mixed blocks save'
    $id=[int](Query "SELECT ResourceID FROM LearningResources WHERE Title='$title'")
    $section=[int](Query "SELECT SectionID FROM LessonSections WHERE ResourceID=$id")
    $media=[int](Query "SELECT MediaID FROM LessonMedia WHERE SectionID=$section")
    Check ((Query "SELECT STRING_AGG(BlockType,',') WITHIN GROUP(ORDER BY SortOrder) FROM LessonBlocks WHERE SectionID=$section") -eq 'text,image,text') 'Block order saved'
    $body=Read-Body (Get-Page $student "/Students/LessonViewer.aspx?LessonID=$id")
    $body=$body.Substring($body.IndexOf("<section class='lesson-section'>"))
    Check ($body.IndexOf('First ordered paragraph') -lt $body.IndexOf("LessonMedia.ashx?id=$media") -and $body.IndexOf("LessonMedia.ashx?id=$media") -lt $body.IndexOf('Last ordered paragraph')) 'Student sees text-image-text order'
    $editor=Read-Body (Get-Page $admin "/Admin/AddLesson.aspx?id=$id")
    Check ($editor.Contains('First ordered paragraph') -and $editor.Contains('Last ordered paragraph') -and $editor.Contains('Blocks')) 'Editor reloads saved blocks'
    $values.sectionId_0=[string]$section;$values.blockMedia_0_1=[string]$media;$values.blockOrder_0='2,1,0'
    Check ([int](Save-Lesson "/Admin/AddLesson.aspx?id=$id" $values).StatusCode -eq 302) 'Reordered blocks save without reupload'
    $section=[int](Query "SELECT SectionID FROM LessonSections WHERE ResourceID=$id")
    Check ((Query "SELECT Body FROM LessonBlocks WHERE SectionID=$section AND SortOrder=1") -eq 'Last ordered paragraph') 'Reordered text persisted'
    $values.sectionId_0=[string]$section;$values.blockMedia_0_1=[string](Query "SELECT MediaID FROM LessonMedia WHERE SectionID=$section")
    $values.blockOrder_0='0,2'
    Check ([int](Save-Lesson "/Admin/AddLesson.aspx?id=$id" $values).StatusCode -eq 302) 'Removing image block saves'
    Check ((Query "SELECT COUNT(*) FROM LessonMedia m JOIN LessonSections s ON s.SectionID=m.SectionID WHERE ResourceID=$id") -eq 0) 'Removed block media deleted'
    $values.sectionId_0=[string](Query "SELECT SectionID FROM LessonSections WHERE ResourceID=$id")
    $values.blockOrder_0='0,2,3';$values.blockType_0_3='video'
    $response=Save-Lesson "/Admin/AddLesson.aspx?id=$id" $values
    Check ([int]$response.StatusCode -eq 200 -and (Read-Body $response).Contains('Choose a file for each')) 'Empty video block gives clear validation'
    Check ((Query "SELECT COUNT(*) FROM LessonBlocks b JOIN LessonSections s ON s.SectionID=b.SectionID WHERE ResourceID=$id") -eq 2) 'Rejected save preserves ordered blocks'
    Write-Output "Passed $script:checks block checks."
}
finally {
    if ($id -gt 0) {
        $command=$connection.CreateCommand();$command.CommandText="SELECT FilePath FROM LessonMedia m JOIN LessonSections s ON s.SectionID=m.SectionID WHERE ResourceID=$id AND FilePath IS NOT NULL"
        $reader=$command.ExecuteReader();$paths=@();while($reader.Read()){$paths+=$reader.GetString(0)};$reader.Close()
        $null=Query "DELETE FROM LearningResources WHERE ResourceID=$id"
        foreach($path in $paths){$file=Join-Path "$PSScriptRoot/../App_Data/LessonMedia" $path;if(Test-Path -LiteralPath $file){Remove-Item -LiteralPath $file}}
    }
    $connection.Dispose();$admin.Dispose();$student.Dispose();$guest.Dispose()
}
