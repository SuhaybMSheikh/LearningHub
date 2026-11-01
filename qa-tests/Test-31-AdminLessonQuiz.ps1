# Phase 2.6 — Admin lessons (AddLesson / ManageResources) and quizzes (AddQuiz). All created titles start QA_TEST_.
. (Join-Path $PSScriptRoot 'QaHttp.ps1')
$A = New-QaSession; $null = Invoke-QaLogin $A 'admin@learninghub.local' 'AdminTest!2026'
$S = New-QaSession; $null = Invoke-QaLogin $S 'qa_test_student2@example.com' 'QaTest!2026pw'
$AL = '/Admin/AddLesson.aspx'; $MR = '/Admin/ManageResources.aspx'; $AQ = '/Admin/AddQuiz.aspx'
function Lessons { [int](Invoke-QaSql 'SELECT COUNT(*) FROM LearningResources') }
function SaveLesson([string]$path, [string]$title, [string[]]$sections, [hashtable]$extra) {
    $g = Invoke-QaGet $A $path
    $f = @{ txtTitle = $title; ddlCategory = '1'; txtSummary = ''; txtNewCategory = ''; sectionOrder = (0..($sections.Count - 1) -join ',') }
    if ($sections.Count -eq 0) { $f.sectionOrder = '' }
    for ($i = 0; $i -lt $sections.Count; $i++) { $f["sectionId_$i"] = '0'; $f["sectionTitle_$i"] = "QA_TEST_ Section $($i+1)"; $f["blockOrder_$i"] = '0'; $f["blockType_${i}_0"] = 'text'; $f["blockText_${i}_0"] = $sections[$i] }
    if ($extra) { foreach ($k in $extra.Keys) { $f[$k] = $extra[$k] } }
    $r = Invoke-QaPostBack $A $path $f 'btnSave' -Html $g.Html
    $r | Add-Member -NotePropertyName Msg -NotePropertyValue ([System.Net.WebUtility]::HtmlDecode((Get-QaText $r.Html 'lblMessage'))) -Force; $r
}
function LId([string]$title) { Invoke-QaSql "SELECT CAST(MAX(ResourceID) AS varchar) FROM LearningResources WHERE Title=N'$title'" }

$b = Lessons; $r = SaveLesson $AL 'QA_TEST_ Lesson One' @('QA_TEST_ body of section one.')
Add-QaResult 'AL01' $AL 'Insert valid lesson (1 text section)' 'QA_TEST_ Lesson One' 'Saved, redirect' "HTTP $($r.Status) $($r.Location); lessons $b->$(Lessons)" $(if ($r.Status -eq 302 -and (Lessons) -eq $b + 1) {'PASS'} else {'FAIL'})
$L1 = LId 'QA_TEST_ Lesson One'
$b = Lessons; $r = SaveLesson $AL '' @('x x x x x')
Add-QaResult 'AL02' $AL 'Empty title' "''" 'Message, nothing saved' "msg='$($r.Msg)'; lessons $b->$(Lessons)" $(if ($b -eq (Lessons) -and $r.Status -eq 200) {'PASS'} else {'FAIL'})
$b = Lessons; $r = SaveLesson $AL ('QA_TEST_' + ('t' * 150)) @('x x x x x')
Add-QaResult 'AL03' $AL 'Title over 150 chars (scripted)' '158 chars' 'Message, nothing saved' "msg='$($r.Msg)'; lessons $b->$(Lessons)" $(if ($b -eq (Lessons) -and $r.Msg -match '3-150') {'PASS'} else {'FAIL'})
$b = Lessons; $r = SaveLesson $AL 'QA_TEST_ No sections' @()
Add-QaResult 'AL04' $AL 'Lesson with zero sections' 'sectionOrder empty' 'Clear message' "msg='$($r.Msg)'; lessons $b->$(Lessons)" $(if ($b -eq (Lessons) -and $r.Msg -notmatch 'Invalid section order') {'PASS'} else {'FAIL'})
$b = Lessons; $r = SaveLesson $AL 'QA_TEST_ Too many' (1..31 | ForEach-Object { "QA_TEST_ text $_" })
Add-QaResult 'AL05' $AL '31 sections (over limit) — message text' '31 sections' 'Readable message' "msg='$($r.Msg)'; lessons $b->$(Lessons)" $(if ($b -eq (Lessons) -and $r.Msg -notmatch 'â€') {'PASS'} else {'FAIL'})
$b = Lessons; $r = SaveLesson $AL 'QA_TEST_ <i>html</i> title' @('x x x x x')
Add-QaResult 'AL06' $AL 'HTML in title' "'<i>html</i>'" 'Friendly rejection' "HTTP $($r.Status); YSOD=$(Test-QaYsod $r.Html); lessons $b->$(Lessons)" $(if ($r.Status -eq 200) {'PASS'} else {'FAIL'})
$b = Lessons; $r = SaveLesson $AL 'QA_TEST_ Section too long' @('Q' * 20001)
Add-QaResult 'AL07' $AL 'Text block over 20,000 chars' '20,001 chars' 'Message, nothing saved' "msg='$($r.Msg)'; lessons $b->$(Lessons)" $(if ($b -eq (Lessons) -and $r.Msg -match '20,000') {'PASS'} else {'FAIL'})
$long = ('QA_TEST_long_unbroken_' + ('W' * 19978))
$b = Lessons; $r = SaveLesson $AL 'QA_TEST_ Lesson Two' @($long)
$L2 = LId 'QA_TEST_ Lesson Two'
Add-QaResult 'AL08' $AL 'Lesson with 20,000-char unbroken text' '20,000 chars' 'Saved' "HTTP $($r.Status) $($r.Location); lessons $b->$(Lessons)" $(if ($r.Status -eq 302) {'PASS'} else {'FAIL'})
$v = Invoke-QaGet $S "/Students/LessonViewer.aspx?LessonID=$L2"
Add-QaResult 'AL09' '/Students/LessonViewer.aspx' 'Student views 20,000-char lesson' "LessonID=$L2" 'All text shown; page loads' "HTTP $($v.Status); full text present=$($v.Html.Contains($long)); size=$($v.Html.Length) bytes" $(if ($v.Html.Contains($long)) {'PASS'} else {'FAIL'})
$v = Invoke-QaGet $S "/Students/LessonViewer.aspx?LessonID=$L1"
Add-QaResult 'AL10' '/Students/LessonViewer.aspx' 'Lesson with no quiz' "LessonID=$L1" 'No quiz link; discussion link shown' "quiz link visible=$($v.Html -match 'Quiz.aspx\?QuizID'); section shown=$($v.Html -match 'QA_TEST_ body of section one')" $(if ($v.Html -notmatch 'Quiz.aspx\?QuizID' -and $v.Html -match 'QA_TEST_ body of section one') {'PASS'} else {'FAIL'})
$r = SaveLesson "${AL}?id=$L1" 'QA_TEST_ Lesson One (edited)' @('QA_TEST_ edited body.')
Add-QaResult 'AL11' "${AL}?id=" 'Edit lesson' 'title -> (edited)' 'Saved' "HTTP $($r.Status); DB title=$(Invoke-QaSql "SELECT Title FROM LearningResources WHERE ResourceID=$L1")" $(if ($r.Status -eq 302 -and (Invoke-QaSql "SELECT Title FROM LearningResources WHERE ResourceID=$L1") -eq 'QA_TEST_ Lesson One (edited)') {'PASS'} else {'FAIL'})

# Quiz authoring on Lesson Two
function SaveQuiz([string]$path, [string]$title, [string]$lesson, [array]$qs) {
    $g = Invoke-QaGet $A $path
    $f = @{ txtTitle = $title; ddlLesson = $lesson; questionOrder = ((0..($qs.Count - 1)) -join ',') }
    if ($qs.Count -eq 0) { $f.questionOrder = '' }
    for ($i = 0; $i -lt $qs.Count; $i++) { $f["type_$i"] = $qs[$i][0]; $f["text_$i"] = $qs[$i][1]; $f["answer_$i"] = $qs[$i][2]; if ($qs[$i].Count -gt 3) { $f["options_$i"] = $qs[$i][3] } }
    $r = Invoke-QaPostBack $A $path $f 'btnSave' -Html $g.Html
    $r | Add-Member -NotePropertyName Msg -NotePropertyValue ([System.Net.WebUtility]::HtmlDecode((Get-QaText $r.Html 'lblMessage'))) -Force; $r
}
function Quizzes { [int](Invoke-QaSql 'SELECT COUNT(*) FROM Assessments') }
$b = Quizzes; $r = SaveQuiz $AQ 'QA_TEST_ Quiz' $L2 @()
Add-QaResult 'AQ01' $AQ 'Quiz with zero questions' '0 questions' 'Message, nothing saved' "msg='$($r.Msg)'; quizzes $b->$(Quizzes)" $(if ($b -eq (Quizzes) -and $r.Msg -match '1-100') {'PASS'} else {'FAIL'})
$b = Quizzes; $r = SaveQuiz $AQ 'QA_TEST_ Quiz' $L2 @(, @('MultipleChoice', 'QA_TEST_ Pick one', '1', 'Only option'))
Add-QaResult 'AQ02' $AQ 'Multiple choice with 1 option' '1 option' 'Message' "msg='$($r.Msg)'; quizzes $b->$(Quizzes)" $(if ($b -eq (Quizzes) -and $r.Msg -match '2-6') {'PASS'} else {'FAIL'})
$b = Quizzes; $r = SaveQuiz $AQ 'QA_TEST_ Quiz' $L2 @(, @('MultipleChoice', 'QA_TEST_ Pick one', '3', "A`nB"))
Add-QaResult 'AQ03' $AQ 'Correct option number out of range' 'answer=3 of 2' 'Message' "msg='$($r.Msg)'" $(if ($b -eq (Quizzes) -and $r.Msg -match 'correct option') {'PASS'} else {'FAIL'})
$b = Quizzes; $r = SaveQuiz $AQ 'QA_TEST_ Quiz' $L2 @(, @('TrueFalse', 'QA_TEST_ Is 2 < 3?', 'Maybe'))
Add-QaResult 'AQ04' $AQ 'True/False with invalid answer' "answer='Maybe'" 'Message' "msg='$($r.Msg)'" $(if ($b -eq (Quizzes) -and $r.Msg -match 'True or False') {'PASS'} else {'FAIL'})
$qs = @(@('TrueFalse', 'QA_TEST_ Water has zero calories.', 'True'), @('MultipleChoice', 'QA_TEST_ Which is a protein source?', '2', "Apple`nChicken`nRice"), @('ShortAnswer', 'QA_TEST_ Name the macronutrient in olive oil.', 'Fat'))
$b = Quizzes; $r = SaveQuiz $AQ 'QA_TEST_ Quiz' $L2 $qs
$QZ = Invoke-QaSql "SELECT CAST(AssessmentID AS varchar) FROM Assessments WHERE ResourceID=$L2 AND IsDeleted=0"
Add-QaResult 'AQ05' $AQ 'Create quiz: TF + MCQ + short answer' '3 questions' 'Saved' "HTTP $($r.Status) $($r.Location); quizzes $b->$(Quizzes); id=$QZ" $(if ($r.Status -eq 302 -and $QZ) {'PASS'} else {'FAIL'})
$r = Invoke-QaGet $A "${AQ}?LessonID=$L2"
Add-QaResult 'AQ06' "${AQ}?LessonID=" 'Add a second quiz to the same lesson' "LessonID=$L2" 'Redirect to existing quiz' "HTTP $($r.Status) -> $($r.Location)" $(if ($r.Location -eq "/Admin/AddQuiz.aspx?id=$QZ") {'PASS'} else {'FAIL'})

# Student takes it: MCQ + short answer with different case and spaces
$qp = "/Students/Quiz.aspx?QuizID=$QZ"
$g = Invoke-QaGet $S $qp
$r = Invoke-QaPostBack $S $qp @{ 'ctl00$MainContent$rptQuestions$ctl00$rblAnswer' = 'True'; 'ctl00$MainContent$rptQuestions$ctl01$rblAnswer' = '2'; 'ctl00$MainContent$rptQuestions$ctl02$txtAnswer' = '  fAT  ' } 'btnSubmit' -Html $g.Html
$score = Get-QaText (Invoke-QaGet $S $r.Location).Html 'lblScore'
Add-QaResult 'AQ07' $qp 'Student: MCQ + short answer (case/spaces ignored)' "True / option 2 / '  fAT  '" '100%' "score=$score; options rendered=$(([regex]::Matches($g.Html, 'value="[123]"')).Count)" $(if ($score -eq '100%') {'PASS'} else {'FAIL'})

# Admin edits the quiz while a student has it open
$g = Invoke-QaGet $S $qp
$r = SaveQuiz "${AQ}?id=$QZ" 'QA_TEST_ Quiz v2' '' $qs
$sr = Invoke-QaPostBack $S $qp @{ 'ctl00$MainContent$rptQuestions$ctl00$rblAnswer' = 'True'; 'ctl00$MainContent$rptQuestions$ctl01$rblAnswer' = '2'; 'ctl00$MainContent$rptQuestions$ctl02$txtAnswer' = 'Fat' } 'btnSubmit' -Html $g.Html
Add-QaResult 'AQ08' $qp 'Quiz edited by Admin while student is answering' 'student submits stale form' "'quiz changed' message, nothing saved" "admin save -> $($r.Status) $($r.Location); student HTTP $($sr.Status); msg='$(Get-QaText $sr.Html 'lblMessage')'" $(if ((Get-QaText $sr.Html 'lblMessage') -match 'changed') {'PASS'} else {'FAIL'})
$g2 = Invoke-QaGet $A "${AQ}?id=$QZ"
$sameTwice = Invoke-QaPostBack $A "${AQ}?id=$QZ" @{ txtTitle = 'QA_TEST_ Quiz v3'; questionOrder = '0'; type_0 = 'TrueFalse'; text_0 = 'QA_TEST_ tab A'; answer_0 = 'True' } 'btnSave' -Html $g2.Html
$staleTab = Invoke-QaPostBack $A "${AQ}?id=$QZ" @{ txtTitle = 'QA_TEST_ Quiz from stale tab'; questionOrder = '0'; type_0 = 'TrueFalse'; text_0 = 'QA_TEST_ tab B'; answer_0 = 'False' } 'btnSave' -Html $g2.Html
Add-QaResult 'AQ09' "${AQ}?id=" 'Same quiz edited in two Admin tabs' 'tab A saves, then stale tab B saves' 'Second save refused (optimistic concurrency)' "tab A -> $($sameTwice.Status); tab B -> $($staleTab.Status) msg='$([System.Net.WebUtility]::HtmlDecode((Get-QaText $staleTab.Html 'lblMessage')))'; title now=$(Invoke-QaSql "SELECT Title FROM Assessments WHERE AssessmentID=$QZ")" $(if ((Invoke-QaSql "SELECT Title FROM Assessments WHERE AssessmentID=$QZ") -eq 'QA_TEST_ Quiz v3') {'PASS'} else {'FAIL'})

# Lesson delete paths
function DeleteLesson([string]$title) {
    $m = Invoke-QaGet $A $MR
    foreach ($row in [regex]::Matches($m.Html, '<tr>.*?</tr>', 'Singleline')) {
        if ($row.Value.Contains('>' + [System.Net.WebUtility]::HtmlEncode($title) + '</a>')) {
            $t = [regex]::Match($row.Value, "__doPostBack\(&#39;([^&]+)&#39;,&#39;([^&]*)&#39;\)")
            $r = Invoke-QaPostBack $A $MR @{} $null -EventTarget $t.Groups[1].Value -EventArgument $t.Groups[2].Value -Html $m.Html
            return @{ R = $r; Html = $m.Html; T = $t; Confirm = $row.Value.Contains('return confirm(') }
        }
    }
}
$b = Lessons; $d = DeleteLesson 'QA_TEST_ Lesson One (edited)'
Add-QaResult 'ADL1' $MR 'Delete lesson with no dependents' 'QA_TEST_ Lesson One (edited)' 'Deleted (sections cascade), confirm prompt' "msg='$(Get-QaText $d.R.Html 'lblResourceMessage')'; lessons $b->$(Lessons); sections left=$(Invoke-QaSql "SELECT COUNT(*) FROM LessonSections WHERE ResourceID=$L1"); confirm=$($d.Confirm)" $(if ((Lessons) -eq $b - 1 -and $d.Confirm) {'PASS'} else {'FAIL'})
$again = Invoke-QaPostBack $A $MR @{} $null -EventTarget $d.T.Groups[1].Value -EventArgument $d.T.Groups[2].Value -Html $d.Html
Add-QaResult 'ADL2' $MR 'Delete the same lesson twice (stale page)' 'replay' 'Friendly, nothing else deleted' "HTTP $($again.Status); msg='$(Get-QaText $again.Html 'lblResourceMessage')'; lessons=$(Lessons)" $(if ($again.Status -eq 200 -and (Lessons) -eq $b - 1) {'PASS'} else {'FAIL'})
$b = Lessons; $d = DeleteLesson 'QA_TEST_ Lesson Two'
Add-QaResult 'ADL3' $MR 'Delete lesson that has a quiz + submissions' 'QA_TEST_ Lesson Two' 'Blocked with friendly message (or intentional cascade)' "msg='$(Get-QaText $d.R.Html 'lblResourceMessage')'; lessons $b->$(Lessons); YSOD=$(Test-QaYsod $d.R.Html)" $(if ((Lessons) -eq $b -and -not (Test-QaYsod $d.R.Html)) {'PASS'} else {'FAIL'})

# F05 clean reproduction: lesson whose quiz was deleted and never attempted
$r = SaveLesson $AL 'QA_TEST_ Lesson Three' @('QA_TEST_ lesson three body.')
$L3 = LId 'QA_TEST_ Lesson Three'
$r = SaveQuiz $AQ 'QA_TEST_ Quiz three' $L3 @(, @('TrueFalse', 'QA_TEST_ question', 'True'))
$Q3 = Invoke-QaSql "SELECT CAST(AssessmentID AS varchar) FROM Assessments WHERE ResourceID=$L3 AND IsDeleted=0"
$g = Invoke-QaGet $A "${AQ}?id=$Q3"
$del = Invoke-QaPostBack $A "${AQ}?id=$Q3" @{} 'btnDelete' -Html $g.Html
$b = Lessons; $d = DeleteLesson 'QA_TEST_ Lesson Three'
Add-QaResult 'ADL4' $MR 'Delete a lesson whose quiz was deleted (no submissions, no posts, no enrolments)' 'QA_TEST_ Lesson Three' 'Lesson can be deleted' "quiz delete -> $($del.Location); assessment row kept (IsDeleted=1): $(Invoke-QaSql "SELECT COUNT(*) FROM Assessments WHERE ResourceID=$L3"); lesson delete msg='$(Get-QaText $d.R.Html 'lblResourceMessage')'; lessons $b->$(Lessons)" $(if ((Lessons) -eq $b - 1) {'PASS'} else {'FAIL'})
$ql = Invoke-QaGet $S '/Students/Quiz.aspx'
Add-QaResult 'AQ10' '/Students/Quiz.aspx' 'Deleted quiz hidden from students' 'after quiz three deleted' 'Not listed; direct URL says not found' "listed=$($ql.Html -match 'QA_TEST_ Quiz three'); direct=$(Get-QaText (Invoke-QaGet $S "/Students/Quiz.aspx?QuizID=$Q3").Html 'lblMessage')" $(if ($ql.Html -notmatch 'QA_TEST_ Quiz three') {'PASS'} else {'FAIL'})
"L2=$L2 L3=$L3 QZ=$QZ Q3=$Q3"
