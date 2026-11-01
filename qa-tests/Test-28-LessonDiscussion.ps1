# Phase 2.5 — Lesson Viewer + Discussion board (Student2 = QA_TEST_ account; posts start with QA_TEST_).
. (Join-Path $PSScriptRoot 'QaHttp.ps1')
$S = New-QaSession; $null = Invoke-QaLogin $S 'qa_test_student2@example.com' 'QaTest!2026pw'
$S1 = New-QaSession; $null = Invoke-QaLogin $S1 'tp078889@mail.apu.edu.my' 'Tp078889@2410'
$uid = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'qa_test_student2@example.com'"
$LV = '/Students/LessonViewer.aspx'

$r = Invoke-QaGet $S "${LV}?LessonID=1"
$title = Invoke-QaSql 'SELECT Title FROM LearningResources WHERE ResourceID=1'
Add-QaResult 'LV01' $LV 'Open a lesson' 'LessonID=1' 'Title, content, quiz + discussion links, Mark complete' "title shown=$($r.Html.Contains([System.Net.WebUtility]::HtmlEncode($title))); quiz link=$($r.Html -match 'Quiz.aspx\?QuizID=1'); discuss link=$($r.Html -match 'Discussion.aspx\?LessonID=1'); complete btn=$($r.Html -match 'btnComplete')" $(if ($r.Html -match 'Quiz.aspx\?QuizID=1' -and $r.Html -match 'btnComplete') {'PASS'} else {'FAIL'})
$x = Invoke-QaPostBack $S "${LV}?LessonID=1" @{} 'btnComplete' -Html $r.Html
$after = Invoke-QaGet $S $x.Location
$rows = Invoke-QaSql "SELECT COUNT(*) FROM Enrollments WHERE UserID='$uid' AND ResourceID=1"
Add-QaResult 'LV02' $LV 'Mark lesson complete' 'click button' 'PRG redirect; status Completed; 1 Enrollments row' "302 -> $($x.Location); progress='$(Get-QaText $after.Html 'lblProgress')'; rows=$rows; button hidden=$($after.Html -notmatch 'btnComplete')" $(if ($x.Status -eq 302 -and (Get-QaText $after.Html 'lblProgress') -eq 'Completed' -and $rows -eq '1') {'PASS'} else {'FAIL'})
$x = Invoke-QaPostBack $S "${LV}?LessonID=1" @{} 'btnComplete' -Html $r.Html
Add-QaResult 'LV03' $LV 'Replay Mark-complete POST' 'old form re-posted' 'No duplicate row' "HTTP $($x.Status); rows=$(Invoke-QaSql "SELECT COUNT(*) FROM Enrollments WHERE UserID='$uid' AND ResourceID=1")" $(if ((Invoke-QaSql "SELECT COUNT(*) FROM Enrollments WHERE UserID='$uid' AND ResourceID=1") -eq '1') {'PASS'} else {'FAIL'})
$r2 = Invoke-QaGet $S "${LV}?LessonID=2"
$x = Invoke-QaPostBack $S "${LV}?LessonID=999999" @{} 'btnComplete' -Html $r2.Html
Add-QaResult 'LV04' $LV 'Mark-complete posted for a non-existent lesson (tampered URL / lesson deleted meanwhile)' 'form of LessonID=2 posted to LessonID=999999' 'Friendly message, no crash' "HTTP $($x.Status); YSOD=$(Test-QaYsod $x.Html); exception='$([regex]::Match($x.Html, '<title>\s*(.*?)\s*</title>', 'Singleline').Groups[1].Value.Substring(0, [Math]::Min(110, [regex]::Match($x.Html, '<title>\s*(.*?)\s*</title>', 'Singleline').Groups[1].Value.Length)))'" $(if ($x.Status -lt 500 -and -not (Test-QaYsod $x.Html)) {'PASS'} else {'FAIL'})
$d = Invoke-QaGet $S '/Students/Dashboard.aspx'
Add-QaResult 'LV05' '/Students/Dashboard.aspx' 'Completed lesson reflected on dashboard' 'after LV02' 'Lessons completed: 1; lesson listed' "completed='$(Get-QaText $d.Html 'lblCompleted')'; listed=$($d.Html.Contains([System.Net.WebUtility]::HtmlEncode($title)))" $(if ((Get-QaText $d.Html 'lblCompleted') -eq '1') {'PASS'} else {'FAIL'})

# Discussion board
$DP = '/Students/Discussion.aspx'
function Posts { [int](Invoke-QaSql "SELECT COUNT(*) FROM DiscussionPosts WHERE UserID='$uid'") }
function Post([string]$lesson, [string]$text) { $g = Invoke-QaGet $S $DP; Invoke-QaPostBack $S $DP @{ ddlLesson = $lesson; txtPost = $text } 'btnPost' -Html $g.Html }
$b = Posts; $x = Post '0' 'QA_TEST_ no lesson chosen here'
Add-QaResult 'DS01' $DP 'Post without choosing a lesson' 'All lessons + text' 'Message, nothing saved' "msg='$(Get-QaText $x.Html 'lblMessage')'; posts $b->$(Posts)" $(if ($b -eq (Posts) -and (Get-QaText $x.Html 'lblMessage') -match 'Choose a lesson') {'PASS'} else {'FAIL'})
$x = Post '1' 'QA_TEST'
Add-QaResult 'DS02' $DP 'Post too short (<10 chars)' "'QA_TEST'" 'Message, nothing saved' "msg='$(Get-QaText $x.Html 'lblMessage')'; posts $b->$(Posts)" $(if ($b -eq (Posts)) {'PASS'} else {'FAIL'})
$x = Post '1' ('QA_TEST_' + ('x' * 1995))
Add-QaResult 'DS03' $DP 'Post over 2000 chars (scripted)' '2003 chars' 'Message, nothing saved' "msg='$(Get-QaText $x.Html 'lblMessage')'; posts $b->$(Posts)" $(if ($b -eq (Posts)) {'PASS'} else {'FAIL'})
$x = Post '1' '   '
Add-QaResult 'DS04' $DP 'Whitespace-only post' "'   '" 'Message, nothing saved' "msg='$(Get-QaText $x.Html 'lblMessage')'; posts $b->$(Posts)" $(if ($b -eq (Posts)) {'PASS'} else {'FAIL'})
$x = Post '1' 'QA_TEST_ I <b>love</b> this lesson'
Add-QaResult 'DS05' $DP 'HTML tag in post' "'<b>love</b>'" 'Encoded or friendly rejection' "HTTP $($x.Status); YSOD=$(Test-QaYsod $x.Html); posts $b->$(Posts)" $(if ($x.Status -eq 200 -and -not (Test-QaYsod $x.Html)) {'PASS'} else {'FAIL'})

$special = "QA_TEST_ post: O'Brien & ""quotes"" <3 > 2 " + [char]0x674E + ' ' + [char]::ConvertFromUtf32(0x1F600) + " '; DROP TABLE DiscussionPosts;--"
$g = Invoke-QaGet $S $DP
$x = Invoke-QaPostBack $S $DP @{ ddlLesson = '1'; txtPost = $special } 'btnPost' -Html $g.Html
$postId = Invoke-QaSql "SELECT TOP 1 PostID FROM DiscussionPosts WHERE UserID='$uid' ORDER BY PostID DESC"
$exact = Invoke-QaSql "SELECT CASE WHEN Content = N'QA_TEST_ post: O''Brien & ""quotes"" <3 > 2 ' + NCHAR(26446) + N' ' + NCHAR(55357) + NCHAR(56832) + N' ''; DROP TABLE DiscussionPosts;--' THEN 'EXACT' ELSE 'DIFF' END FROM DiscussionPosts WHERE PostID=$postId"
$pd = Invoke-QaGet $S1 "/Students/PostDetail.aspx?PostID=$postId"
$encOk = $pd.Html.Contains('O&#39;Brien &amp; &quot;quotes&quot; &lt;3 &gt; 2')
Add-QaResult 'DS06' $DP 'Valid post with apostrophes, &, quotes, <3, unicode, emoji, SQL text' $special 'Saved exactly; shown HTML-encoded to other students' "HTTP $($x.Status); posts $b->$(Posts); DB=$exact; PostDetail as Student1 encoded=$encOk; status msg='$(Get-QaText $x.Html 'lblMessage')'" $(if ($exact -eq 'EXACT' -and $encOk) {'PASS'} else {'FAIL'})
# Refresh = browser re-POST of the same form
$b = Posts
$y = Invoke-QaPostBack $S $DP @{ ddlLesson = '1'; txtPost = $special } 'btnPost' -Html $g.Html
Add-QaResult 'DS07' $DP 'Refresh after posting (browser re-sends the POST)' 'identical POST re-sent' 'No duplicate (Post-Redirect-Get)' "first POST returned HTTP $($x.Status) (no redirect); re-send -> HTTP $($y.Status); posts $b->$(Posts)" $(if ($b -eq (Posts)) {'PASS'} else {'FAIL'})

# Replies
$PD = "/Students/PostDetail.aspx?PostID=$postId"
function Replies { [int](Invoke-QaSql "SELECT COUNT(*) FROM Comments WHERE PostID=$postId") }
$g = Invoke-QaGet $S1 $PD; $b = Replies
$x = Invoke-QaPostBack $S1 $PD @{ txtReply = 'a' } 'btnReply' -Html $g.Html
Add-QaResult 'DS08' '/Students/PostDetail.aspx' 'Reply too short' "'a'" 'Message, nothing saved' "msg='$(Get-QaText $x.Html 'lblMessage')'; replies $b->$(Replies)" $(if ($b -eq (Replies)) {'PASS'} else {'FAIL'})
$g = Invoke-QaGet $S $PD
$x = Invoke-QaPostBack $S $PD @{ txtReply = 'QA_TEST_ reply & <3' } 'btnReply' -Html $g.Html
$re = Invoke-QaGet $S $x.Location
Add-QaResult 'DS09' '/Students/PostDetail.aspx' 'Valid reply (by QA student on own thread)' "'QA_TEST_ reply & <3'" 'PRG redirect; reply listed encoded' "302 -> $($x.Location); replies $b->$(Replies); encoded shown=$($re.Html.Contains('QA_TEST_ reply &amp; &lt;3'))" $(if ($x.Status -eq 302 -and (Replies) -eq $b + 1 -and $re.Html.Contains('QA_TEST_ reply &amp; &lt;3')) {'PASS'} else {'FAIL'})
$x = Invoke-QaPostBack $S '/Students/PostDetail.aspx?PostID=999999' @{ txtReply = 'QA_TEST_ orphan reply' } 'btnReply' -Html $g.Html
Add-QaResult 'DS10' '/Students/PostDetail.aspx' 'Reply posted to non-existent post (tampered URL)' 'PostID=999999' 'Friendly message, nothing saved' "HTTP $($x.Status); msg='$(Get-QaText $x.Html 'lblMessage')'; YSOD=$(Test-QaYsod $x.Html)" $(if ($x.Status -eq 200 -and (Get-QaText $x.Html 'lblMessage') -match 'not found') {'PASS'} else {'FAIL'})
$list = Invoke-QaGet $S1 '/Students/Discussion.aspx?LessonID=1'
Add-QaResult 'DS11' $DP 'Other students see the post in the list (encoded preview)' 'Student1, LessonID=1' 'Listed, encoded, reply count' "listed=$($list.Html -match 'QA_TEST_ post: O&#39;Brien'); edit/delete own post controls present=$($list.Html -match 'Edit|Delete')" $(if ($list.Html -match 'QA_TEST_ post: O&#39;Brien') {'PASS'} else {'FAIL'})
"POST_ID=$postId"
