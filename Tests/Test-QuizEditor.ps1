param([string]$BaseUrl='http://localhost:62441',
    [string]$EmailPickupDirectory = $env:LEARNINGHUB_EMAIL_PICKUP_DIRECTORY,
    [string]$DatabaseConnectionString = 'Data Source=(localdb)\MSSQLLocalDB;Initial Catalog=WAPP_G4;Integrated Security=True')
$ErrorActionPreference='Stop'
$source=Get-Content "$PSScriptRoot/Test-LessonSections.ps1" -Raw
$start=$source.IndexOf('$ErrorActionPreference');$end=$source.IndexOf("`ntry {")
Invoke-Expression ($source.Substring($start,$end-$start).Replace('$PSScriptRoot',$PSScriptRoot))
$quizId=0;$replacement=0
try {
    $null = Complete-Login $admin 'admin.test@learninghub.local' 'AdminTest!2026' '/Admin/Dashboard.aspx'
    $null = Complete-Login $student 'student.test@learninghub.local' 'StudentTest!2026' '/Students/Dashboard.aspx'
    Check ([int](Get-Page $student '/Admin/AddQuiz.aspx').StatusCode -eq 302) 'Student cannot author quizzes'
    Check ([int](Get-Page $guest '/Admin/AddQuiz.aspx').StatusCode -eq 302) 'Guest cannot author quizzes'
    $title='Quiz workflow '+[Guid]::NewGuid().ToString('N')
    $command=$connection.CreateCommand();$command.CommandText="INSERT INTO LearningResources(Title,Description,CategoryID,CreatedBy) OUTPUT INSERTED.ResourceID SELECT @Title,N'Temporary quiz test lesson',MIN(CategoryID),(SELECT TOP 1 UserID FROM Users WHERE Role='Admin') FROM Categories";$null=$command.Parameters.AddWithValue('@Title',$title);$id=[int]$command.ExecuteScalar()
    $list=Read-Body (Get-Page $admin '/Admin/ManageResources.aspx')
    Check ($list.Contains("AddQuiz.aspx?LessonID=$id")) 'Lesson without quiz links to Add Quiz'
    $values=@{
        'ctl00$MainContent$txtTitle'='Mixed question quiz'
        'ctl00$MainContent$ddlLesson'=[string]$id
        'ctl00$MainContent$btnSave'='Save quiz'
        questionOrder='0,1,2';type_0='TrueFalse';text_0='Vegetables are part of a balanced meal.';answer_0='True'
        type_1='MultipleChoice';text_1='Which drink is plain water?';options_1="Water`nCola`nJuice";answer_1='1'
        type_2='ShortAnswer';text_2='Name the nutrient used for muscle repair.';answer_2='Protein'
    }
    $response=Post-Form $admin "/Admin/AddQuiz.aspx?LessonID=$id" $values
    Check ([int]$response.StatusCode -eq 302) 'Mixed question quiz saves atomically'
    $quizId=[int](Query "SELECT AssessmentID FROM Assessments WHERE ResourceID=$id AND IsDeleted=0")
    Check ((Query "SELECT COUNT(*) FROM Questions WHERE AssessmentID=$quizId") -eq 3) 'All three question types saved'
    $list=Read-Body (Get-Page $admin '/Admin/ManageResources.aspx')
    Check ($list.Contains("AddQuiz.aspx?id=$quizId") -and $list.Contains('Manage Quiz')) 'Lesson links directly to its saved quiz'
    Check ([int](Get-Page $admin "/Admin/AddQuiz.aspx?LessonID=$id").StatusCode -eq 302) 'Add link redirects to existing quiz'
    $editor=Read-Body (Get-Page $admin "/Admin/AddQuiz.aspx?id=$quizId")
    Check ($editor.Contains('Mixed question quiz') -and $editor.Contains('ShortAnswer') -and $editor.Contains('Protein')) 'Manage Quiz reloads types and correct answers'
    $values.answer_1='9'
    $response=Post-Form $admin "/Admin/AddQuiz.aspx?id=$quizId" $values
    Check ([int]$response.StatusCode -eq 200 -and (Read-Body $response).Contains('correct option number')) 'Invalid multiple choice answer rejected'
    Check ((Query "SELECT COUNT(*) FROM Questions WHERE AssessmentID=$quizId") -eq 3) 'Invalid save preserves existing questions'
    $values.answer_1='1';$values.questionOrder='2,0,1'
    Check ([int](Post-Form $admin "/Admin/AddQuiz.aspx?id=$quizId" $values).StatusCode -eq 302) 'Editing and reordering questions works'
    $answers=@{
        'ctl00$MainContent$rptQuestions$ctl00$txtAnswer'='  protein  '
        'ctl00$MainContent$rptQuestions$ctl01$rblAnswer'='True'
        'ctl00$MainContent$rptQuestions$ctl02$rblAnswer'='1'
        'ctl00$MainContent$btnSubmit'='Submit answers'
    }
    $response=Post-Form $student "/Students/Quiz.aspx?QuizID=$quizId" $answers
    Check ([int]$response.StatusCode -eq 302) 'Student submits all question types'
    Check ((Query "SELECT TOP 1 Score FROM Submissions WHERE AssessmentID=$quizId ORDER BY SubmissionID DESC") -eq 100) 'Short-answer normalization and mixed scoring produce 100 percent'
    $answers['ctl00$MainContent$rptQuestions$ctl02$rblAnswer']='2'
    $response=Post-Form $student "/Students/Quiz.aspx?QuizID=$quizId" $answers
    Check ([int]$response.StatusCode -eq 302 -and (Query "SELECT TOP 1 Score FROM Submissions WHERE AssessmentID=$quizId ORDER BY SubmissionID DESC") -eq 67) 'Incorrect multiple choice produces expected score'
    $response=Post-Form $admin "/Admin/AddQuiz.aspx?id=$quizId" @{'ctl00$MainContent$btnDelete'='Delete quiz'}
    Check ([int]$response.StatusCode -eq 302 -and (Query "SELECT IsDeleted FROM Assessments WHERE AssessmentID=$quizId")) 'Delete removes quiz from active lessons'
    Check ((Query "SELECT COUNT(*) FROM Submissions WHERE AssessmentID=$quizId") -eq 2) 'Deletion preserves student results'
    $list=Read-Body (Get-Page $admin '/Admin/ManageResources.aspx')
    Check ($list.Contains("AddQuiz.aspx?LessonID=$id") -and -not $list.Contains("AddQuiz.aspx?id=$quizId")) 'Lesson returns to Add Quiz after deletion'
    $page=Read-Body (Get-Page $student "/Students/Quiz.aspx?QuizID=$quizId")
    Check ($page.Contains('Quiz not found')) 'Deleted quiz cannot be taken'
    $values.questionOrder='0,1,2'
    Check ([int](Post-Form $admin "/Admin/AddQuiz.aspx?LessonID=$id" $values).StatusCode -eq 302) 'Replacement quiz can be created'
    Check ((Query "SELECT COUNT(*) FROM Assessments WHERE ResourceID=$id AND IsDeleted=0") -eq 1) 'Only one active quiz per lesson'
    Check (Goes-To (Get-Page $admin '/Admin/ManageQuizzes.aspx') '/Admin/ManageResources.aspx') 'Old quiz management page redirects to lessons'
    Write-Output "Passed $script:checks quiz checks."
}
finally {
    if($id -gt 0) {
        $null=Query "DELETE FROM Submissions WHERE AssessmentID IN(SELECT AssessmentID FROM Assessments WHERE ResourceID=$id)"
        $null=Query "DELETE FROM Questions WHERE AssessmentID IN(SELECT AssessmentID FROM Assessments WHERE ResourceID=$id)"
        $null=Query "DELETE FROM Assessments WHERE ResourceID=$id"
        $null=Query "DELETE FROM LearningResources WHERE ResourceID=$id"
    }
    $connection.Dispose();$admin.Dispose();$student.Dispose();$guest.Dispose()
}
