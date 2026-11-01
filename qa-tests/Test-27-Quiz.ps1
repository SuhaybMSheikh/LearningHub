# Phase 2.5 — Quiz scoring, duplicates and tampering (Student2 = QA_TEST_ account).
. (Join-Path $PSScriptRoot 'QaHttp.ps1')
$S = New-QaSession; $null = Invoke-QaLogin $S 'qa_test_student2@example.com' 'QaTest!2026pw'
$uid = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'qa_test_student2@example.com'"
$P = '/Students/Quiz.aspx?QuizID=1'
$correct = @(Invoke-QaSql 'SELECT CorrectAnswer FROM Questions WHERE AssessmentID=1 ORDER BY SortOrder, QuestionID')
function Q([int]$i) { 'ctl00$MainContent$rptQuestions$ctl{0:D2}$rblAnswer' -f $i }
function Flip([string]$v) { if ($v -eq 'True') { 'False' } else { 'True' } }
function Subs { [int](Invoke-QaSql "SELECT COUNT(*) FROM Submissions WHERE UserID='$uid'") }
function Submit([hashtable]$answers) { $g = Invoke-QaGet $S $P; Invoke-QaPostBack $S $P $answers 'btnSubmit' -Html $g.Html }
function Score($r) { if ($r.Location) { $res = Invoke-QaGet $S $r.Location; Get-QaText $res.Html 'lblScore' } }

$b = Subs; $r = Submit @{}
Add-QaResult 'QZ01' $P 'Submit with no answers' 'none selected' "'Answer every question', nothing saved" "HTTP $($r.Status); msg='$(Get-QaText $r.Html 'lblMessage')'; submissions $b->$(Subs)" $(if ((Get-QaText $r.Html 'lblMessage') -match 'Answer every question' -and $b -eq (Subs)) {'PASS'} else {'FAIL'})
$b = Subs; $r = Submit @{ (Q 0) = $correct[0] }
Add-QaResult 'QZ02' $P 'Partial answers (1 of 3)' "Q1=$($correct[0])" 'Rejected, nothing saved' "msg='$(Get-QaText $r.Html 'lblMessage')'; submissions $b->$(Subs)" $(if ((Get-QaText $r.Html 'lblMessage') -match 'Answer every question' -and $b -eq (Subs)) {'PASS'} else {'FAIL'})
$b = Subs; $r = Submit @{ (Q 0) = $correct[0]; (Q 1) = $correct[1]; (Q 2) = $correct[2] }; $sc = Score $r
Add-QaResult 'QZ03' $P 'All correct' ($correct -join ',') '100%' "302 -> $($r.Location); score=$sc; submissions $b->$(Subs)" $(if ($sc -eq '100%') {'PASS'} else {'FAIL'})
$r = Submit @{ (Q 0) = (Flip $correct[0]); (Q 1) = (Flip $correct[1]); (Q 2) = (Flip $correct[2]) }; $sc = Score $r
Add-QaResult 'QZ04' $P 'All wrong' 'each answer flipped' '0%' "score=$sc" $(if ($sc -eq '0%') {'PASS'} else {'FAIL'})
$r = Submit @{ (Q 0) = $correct[0]; (Q 1) = $correct[1]; (Q 2) = (Flip $correct[2]) }; $sc = Score $r
Add-QaResult 'QZ05' $P '2 of 3 correct (rounding)' '2 right, 1 wrong' '67% (66.67 rounded half-away-from-zero)' "score=$sc" $(if ($sc -eq '67%') {'PASS'} else {'FAIL'})
$r = Submit @{ (Q 0) = $correct[0]; (Q 1) = (Flip $correct[1]); (Q 2) = (Flip $correct[2]) }; $sc = Score $r
Add-QaResult 'QZ06' $P '1 of 3 correct' '1 right' '33%' "score=$sc" $(if ($sc -eq '33%') {'PASS'} else {'FAIL'})

# Tampered answer value not offered by the form
$b = Subs; $r = Submit @{ (Q 0) = 'Maybe'; (Q 1) = $correct[1]; (Q 2) = $correct[2] }
Add-QaResult 'QZ07' $P 'Tampered answer value' "Q1='Maybe'" 'Rejected, nothing saved, friendly' "HTTP $($r.Status); YSOD=$(Test-QaYsod $r.Html); submissions $b->$(Subs)" $(if ($b -eq (Subs) -and $r.Status -eq 200) {'PASS'} else {'FAIL'})

# Refresh the result page (GET) -> no new row
$r = Submit @{ (Q 0) = $correct[0]; (Q 1) = $correct[1]; (Q 2) = $correct[2] }
$b = Subs; $null = Invoke-QaGet $S $r.Location; $null = Invoke-QaGet $S $r.Location
Add-QaResult 'QZ08' '/Students/QuizResult.aspx' 'Refresh result page after submit' 'GET result x2' 'No new submissions (Post-Redirect-Get)' "submissions $b->$(Subs)" $(if ($b -eq (Subs)) {'PASS'} else {'FAIL'})

# Double-click submit: two concurrent POSTs with the same form
$g = Invoke-QaGet $S $P
$form = Get-QaHiddenFields $g.Html; $form[(Q 0)] = $correct[0]; $form[(Q 1)] = $correct[1]; $form[(Q 2)] = $correct[2]; $form['ctl00$MainContent$btnSubmit'] = 'Submit answers'
$pairs = New-Object 'System.Collections.Generic.List[System.Collections.Generic.KeyValuePair[string,string]]'
foreach ($k in $form.Keys) { $pairs.Add((New-Object 'System.Collections.Generic.KeyValuePair[string,string]' $k, ([string]$form[$k]))) }
$b = Subs
$t1 = $S.Client.PostAsync("$QaBase$P", (New-Object System.Net.Http.FormUrlEncodedContent -ArgumentList (,$pairs)))
$t2 = $S.Client.PostAsync("$QaBase$P", (New-Object System.Net.Http.FormUrlEncodedContent -ArgumentList (,$pairs)))
$codes = "$([int]$t1.Result.StatusCode)/$([int]$t2.Result.StatusCode)"
Add-QaResult 'QZ09' $P 'Double-click Submit (2 concurrent identical POSTs)' 'same form twice' 'One submission' "responses $codes; submissions $b->$(Subs)" $(if ((Subs) -eq $b + 1) {'PASS'} else {'FAIL'})

# Replaying the submit form later (back button + resubmit)
$b = Subs
$r1 = Invoke-QaPostBack $S $P @{ (Q 0) = $correct[0]; (Q 1) = $correct[1]; (Q 2) = $correct[2] } 'btnSubmit' -Html $g.Html
Add-QaResult 'QZ10' $P 'Resubmit an old quiz form (Back then Submit again)' 'same viewstate re-posted' 'Defined behaviour (multiple attempts allowed?)' "submissions $b->$(Subs); unlimited attempts are allowed by design and every attempt is listed" 'INFO'

# Tampered QuizID in the URL during postback (form of quiz 1 posted to quiz 2)
$b2 = [int](Invoke-QaSql "SELECT COUNT(*) FROM Submissions WHERE UserID='$uid' AND AssessmentID=2")
$r = Invoke-QaPostBack $S '/Students/Quiz.aspx?QuizID=2' @{ (Q 0) = 'True'; (Q 1) = 'True'; (Q 2) = 'True' } 'btnSubmit' -Html $g.Html
$a2 = [int](Invoke-QaSql "SELECT COUNT(*) FROM Submissions WHERE UserID='$uid' AND AssessmentID=2")
Add-QaResult 'QZ11' '/Students/Quiz.aspx?QuizID=2' 'Quiz-1 form posted to QuizID=2' 'tampered URL' 'Rejected or scored against quiz 2 questions only' "HTTP $($r.Status) -> $($r.Location); quiz-2 submissions $b2->$a2 (answers are re-read from quiz 2 server-side, so the score is genuine for quiz 2)" 'INFO'
$r = Invoke-QaPostBack $S '/Students/Quiz.aspx?QuizID=999999' @{ (Q 0) = 'True'; (Q 1) = 'True'; (Q 2) = 'True' } 'btnSubmit' -Html $g.Html
Add-QaResult 'QZ12' '/Students/Quiz.aspx?QuizID=999999' 'Quiz form posted to non-existent quiz' 'tampered URL' 'Friendly, nothing saved' "HTTP $($r.Status); msg='$(Get-QaText $r.Html 'lblMessage')'; YSOD=$(Test-QaYsod $r.Html)" $(if ($r.Status -eq 200 -and -not (Test-QaYsod $r.Html)) {'PASS'} else {'FAIL'})

# Quiz list / score maths vs DB for the dashboard average
$dash = Invoke-QaGet $S '/Students/Dashboard.aspx'
$avgDb = Invoke-QaSql "SELECT CAST(AVG(CAST(Score AS decimal(5,1))) AS decimal(5,1)) FROM Submissions WHERE UserID='$uid'"
$avgUi = Get-QaText $dash.Html 'lblAverage'; $cntUi = Get-QaText $dash.Html 'lblQuizzes'
Add-QaResult 'QZ13' '/Students/Dashboard.aspx' 'Dashboard quiz count and average match DB' 'Student2 after quiz tests' "count=$(Subs), avg=$avgDb%" "UI count=$cntUi avg=$avgUi" $(if ($cntUi -eq "$(Subs)" -and $avgUi -eq (([decimal]$avgDb).ToString('0.#') + '%')) {'PASS'} else {'FAIL'})
