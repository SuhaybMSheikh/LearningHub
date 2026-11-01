# Phase 2.6 — Manage Users, Manage Discussions / Discussion Detail, Admin Dashboard counts.
. (Join-Path $PSScriptRoot 'QaHttp.ps1')
$A = New-QaSession; $null = Invoke-QaLogin $A 'admin@learninghub.local' 'AdminTest!2026'
$MU = '/Admin/ManageUsers.aspx'
$S2 = New-QaSession; $null = Invoke-QaLogin $S2 'qa_test_student2@example.com' 'QaTest!2026pw'
$uid2 = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'qa_test_student2@example.com'"
$uidU = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'qa_test_unicode@example.com'"
$uidX = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'qa_test_sqli''--@example.com'"
function RowAction([string]$html, [string]$userId, [string]$kind) {
    foreach ($row in [regex]::Matches($html, '<tr>.*?</tr>', 'Singleline')) {
        if ($row.Value -match "<td>$userId</td>") {
            $m = [regex]::Match($row.Value, "__doPostBack\(&#39;([^&]+)&#39;,&#39;($kind\$\d+)&#39;\)")
            return @{ T = $m.Groups[1].Value; Arg = $m.Groups[2].Value; Row = $row.Value }
        }
    }
}
$g = Invoke-QaGet $A $MU
Add-QaResult 'MU01' $MU 'User list loads; names encoded' 'Admin' 'All users, O''Brien encoded' "users in grid=$(([regex]::Matches($g.Html, '<td>\d{3,4}</td>')).Count) / DB $(Invoke-QaSql 'SELECT COUNT(*) FROM Users'); O'Brien encoded=$($g.Html.Contains('O&#39;Brien'))" $(if ($g.Html.Contains('O&#39;Brien')) {'PASS'} else {'FAIL'})

# MU02 promote Student2 -> Admin, check live session picks it up, then demote back
$sel = RowAction $g.Html $uid2 'Select'
$x = Invoke-QaPostBack $A $MU @{} $null -EventTarget $sel.T -EventArgument $sel.Arg -Html $g.Html
$x = Invoke-QaPostBack $A $MU @{ ddlRole = 'Admin' } 'btnSaveRole' -Html $x.Html
$live = Invoke-QaGet $S2 '/Admin/Dashboard.aspx'
$g = Invoke-QaGet $A $MU; $sel = RowAction $g.Html $uid2 'Select'
$x = Invoke-QaPostBack $A $MU @{} $null -EventTarget $sel.T -EventArgument $sel.Arg -Html $g.Html
$x = Invoke-QaPostBack $A $MU @{ ddlRole = 'Student' } 'btnSaveRole' -Html $x.Html
$live2 = Invoke-QaGet $S2 '/Admin/Dashboard.aspx'
Add-QaResult 'MU02' $MU 'Change role Student->Admin->Student; existing session follows' "QA_TEST_ Student Two ($uid2)" 'Role saved; next request uses new role' "as Admin: Student2 session GET /Admin/Dashboard -> $($live.Status) $($live.Location); after demote -> $($live2.Status) $($live2.Location); DB role=$(Invoke-QaSql "SELECT Role FROM Users WHERE UserID='$uid2'")" $(if ($live.Status -eq 200 -and $live2.Location -eq '/Students/Dashboard.aspx') {'PASS'} else {'FAIL'})

# MU03 self role change, MU04 self delete
$me = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'admin@learninghub.local'"
$g = Invoke-QaGet $A $MU; $sel = RowAction $g.Html $me 'Select'
$x = Invoke-QaPostBack $A $MU @{} $null -EventTarget $sel.T -EventArgument $sel.Arg -Html $g.Html
$x = Invoke-QaPostBack $A $MU @{ ddlRole = 'Student' } 'btnSaveRole' -Html $x.Html
Add-QaResult 'MU03' $MU 'Admin demotes own account' "self ($me)" 'Blocked' "msg='$(Get-QaText $x.Html 'lblMessage')'; role=$(Invoke-QaSql "SELECT Role FROM Users WHERE UserID='$me'")" $(if ((Invoke-QaSql "SELECT Role FROM Users WHERE UserID='$me'") -eq 'Admin') {'PASS'} else {'FAIL'})
$g = Invoke-QaGet $A $MU; $del = RowAction $g.Html $me 'Delete'
$x = Invoke-QaPostBack $A $MU @{} $null -EventTarget $del.T -EventArgument $del.Arg -Html $g.Html
Add-QaResult 'MU04' $MU 'Admin deletes own account' "self ($me)" 'Blocked' "msg='$(Get-QaText $x.Html 'lblMessage')'; exists=$(Invoke-QaSql "SELECT COUNT(*) FROM Users WHERE UserID='$me'")" $(if ((Invoke-QaSql "SELECT COUNT(*) FROM Users WHERE UserID='$me'") -eq '1') {'PASS'} else {'FAIL'})
Add-QaResult 'MU05' $MU 'Demote the last Admin' 'n/a' 'Blocked' 'Not executed: would require demoting real Admin accounts (001, 1005). Code at ManageUsers.aspx.cs:61 blocks demoting when COUNT(Admin)<=1, but the check is not atomic (race).' 'N/A' 'STATIC'

# MU06 delete user with activity
$g = Invoke-QaGet $A $MU; $del = RowAction $g.Html $uid2 'Delete'
$x = Invoke-QaPostBack $A $MU @{} $null -EventTarget $del.T -EventArgument $del.Arg -Html $g.Html
Add-QaResult 'MU06' $MU 'Delete user who has plans/submissions/posts' "QA_TEST_ Student Two ($uid2)" 'Blocked with friendly message' "msg='$(Get-QaText $x.Html 'lblMessage')'; exists=$(Invoke-QaSql "SELECT COUNT(*) FROM Users WHERE UserID='$uid2'")" $(if ((Invoke-QaSql "SELECT COUNT(*) FROM Users WHERE UserID='$uid2'") -eq '1' -and (Get-QaText $x.Html 'lblMessage') -match 'activity') {'PASS'} else {'FAIL'})

# MU07 delete a user with no activity (QA SQLi account) — confirmation prompt?
$g = Invoke-QaGet $A $MU; $del = RowAction $g.Html $uidX 'Delete'
$hasConfirm = $del.Row.Contains('confirm(')
$codes = Invoke-QaSql "SELECT COUNT(*) FROM EmailVerificationCodes WHERE UserID='$uidX'"
$x = Invoke-QaPostBack $A $MU @{} $null -EventTarget $del.T -EventArgument $del.Arg -Html $g.Html
Add-QaResult 'MU07' $MU 'Delete user without activity' "QA_TEST_' OR 1=1 -- ($uidX)" 'Confirmation prompt, then deleted; verification codes cascade' "confirm prompt in row=$hasConfirm; msg='$(Get-QaText $x.Html 'lblMessage')'; exists=$(Invoke-QaSql "SELECT COUNT(*) FROM Users WHERE UserID='$uidX'"); codes $codes->$(Invoke-QaSql "SELECT COUNT(*) FROM EmailVerificationCodes WHERE UserID='$uidX'")" $(if ($hasConfirm -and (Invoke-QaSql "SELECT COUNT(*) FROM Users WHERE UserID='$uidX'") -eq '0') {'PASS'} else {'FAIL'})
$x2 = Invoke-QaPostBack $A $MU @{} $null -EventTarget $del.T -EventArgument $del.Arg -Html $g.Html
Add-QaResult 'MU08' $MU 'Delete the same user twice (stale page)' "($uidX) replay" 'Friendly, no other row affected' "HTTP $($x2.Status); msg='$(Get-QaText $x2.Html 'lblMessage')'; users=$(Invoke-QaSql 'SELECT COUNT(*) FROM Users')" $(if ($x2.Status -eq 200) {'PASS'} else {'FAIL'})

# MU09 deleted user's open session is ended
$SU = New-QaSession; $lu = Invoke-QaLogin $SU 'qa_test_unicode@example.com' 'QaTest!2026pw'
$pre = Invoke-QaGet $SU '/Students/Dashboard.aspx'
$g = Invoke-QaGet $A $MU; $del = RowAction $g.Html $uidU 'Delete'
$x = Invoke-QaPostBack $A $MU @{} $null -EventTarget $del.T -EventArgument $del.Arg -Html $g.Html
$post = Invoke-QaGet $SU '/Students/Dashboard.aspx'
Add-QaResult 'MU09' $MU 'User deleted while logged in' "QA_TEST_ O'Brien… ($uidU)" 'Next request is logged out, no crash' "login -> $($lu.Location); before delete $($pre.Status); delete msg='$(Get-QaText $x.Html 'lblMessage')'; after delete -> $($post.Status) $($post.Location)" $(if ($post.Location -like '*Login*') {'PASS'} else {'FAIL'})

# Discussions moderation
$MD = '/Admin/ManageDiscussions.aspx'
$g = Invoke-QaGet $A $MD
Add-QaResult 'MD01' $MD 'Moderation list shows student posts encoded' 'Admin' 'QA posts listed, HTML-encoded' "QA post encoded=$($g.Html.Contains('QA_TEST_ post: O&#39;Brien &amp; &quot;quotes&quot; &lt;3'))" $(if ($g.Html.Contains('QA_TEST_ post: O&#39;Brien &amp; &quot;quotes&quot; &lt;3')) {'PASS'} else {'FAIL'})
$s = Invoke-QaPostBack $A $MD @{ txtSearch = "O'Brien" } 'btnFilter' -Html $g.Html
Add-QaResult 'MD02' $MD 'Search with apostrophe' "O'Brien" 'Finds QA posts, no error' "HTTP $($s.Status); count='$(Get-QaText $s.Html 'lblCount')'" $(if ($s.Status -eq 200 -and (Get-QaText $s.Html 'lblCount') -match '^[1-9]') {'PASS'} else {'FAIL'})
$posts = @(Invoke-QaSql "SELECT CAST(PostID AS varchar) FROM DiscussionPosts WHERE UserID='$uid2' ORDER BY PostID")
$keep = $posts[0]; $dup = $posts[-1]
$dd = "/Admin/DiscussionDetail.aspx?id=$keep"
$g = Invoke-QaGet $A $dd
$rep = [regex]::Match($g.Html, "__doPostBack\(&#39;([^&]+gvReplies[^&]+)&#39;,&#39;(Delete\$\d+)&#39;\)")
$b = Invoke-QaSql "SELECT COUNT(*) FROM Comments WHERE PostID=$keep"
$x = Invoke-QaPostBack $A $dd @{} $null -EventTarget $rep.Groups[1].Value -EventArgument $rep.Groups[2].Value -Html $g.Html
Add-QaResult 'MD03' $dd 'Delete a reply' 'first reply on QA post' 'Reply deleted, confirm prompt' "msg='$(Get-QaText $x.Html 'lblMessage')'; replies $b->$(Invoke-QaSql "SELECT COUNT(*) FROM Comments WHERE PostID=$keep"); confirm=$($g.Html.Contains('Delete this reply?'))" $(if ([int](Invoke-QaSql "SELECT COUNT(*) FROM Comments WHERE PostID=$keep") -eq [int]$b - 1) {'PASS'} else {'FAIL'})
# Thread deleted in another tab, then Delete clicked on a stale detail page
$gd = Invoke-QaGet $A "/Admin/DiscussionDetail.aspx?id=$dup"
$m = Invoke-QaGet $A $MD
$row = [regex]::Matches($m.Html, '<tr>.*?</tr>', 'Singleline') | Where-Object { $_.Value -match "DiscussionDetail.aspx\?id=$dup&" -or $_.Value -match "DiscussionDetail.aspx\?id=$dup""" } | Select-Object -First 1
$t = [regex]::Match($row.Value, "__doPostBack\(&#39;([^&]+)&#39;,&#39;([^&]*)&#39;\)")
$x = Invoke-QaPostBack $A $MD @{} $null -EventTarget $t.Groups[1].Value -EventArgument $t.Groups[2].Value -Html $m.Html
Add-QaResult 'MD04' $MD 'Delete thread (duplicate QA post) from list' "PostID=$dup" 'Thread + replies deleted' "msg='$(Get-QaText $x.Html 'lblMessage')'; exists=$(Invoke-QaSql "SELECT COUNT(*) FROM DiscussionPosts WHERE PostID=$dup")" $(if ((Invoke-QaSql "SELECT COUNT(*) FROM DiscussionPosts WHERE PostID=$dup") -eq '0') {'PASS'} else {'FAIL'})
$x = Invoke-QaPostBack $A "/Admin/DiscussionDetail.aspx?id=$dup" @{} 'btnDelete' -Html $gd.Html
Add-QaResult 'MD05' '/Admin/DiscussionDetail.aspx' 'Delete a thread that was already deleted in another tab' "stale detail page for PostID=$dup" "'already deleted' message" "HTTP $($x.Status) -> $($x.Location) (list then shows 'Thread and its replies deleted.')" $(if ($x.Location -notlike '*deleted=1*') {'PASS'} else {'FAIL'})

# Admin dashboard counts vs SQL
$d = Invoke-QaGet $A '/Admin/Dashboard.aspx'
$sql = Invoke-QaSql "SELECT CONCAT((SELECT COUNT(*) FROM Users),'|',(SELECT COUNT(*) FROM LearningResources),'|',(SELECT COUNT(*) FROM Assessments WHERE IsDeleted=0),'|',(SELECT COUNT(*) FROM FoodItems),'|',(SELECT COUNT(*) FROM Submissions),'|',(SELECT COUNT(*) FROM MealPlans),'|',(SELECT COUNT(*) FROM DiscussionPosts))"
$ui = (@('lblUsers', 'lblLessons', 'lblQuizzes', 'lblIngredients', 'lblSubmissions', 'lblMealPlans', 'lblPosts') | ForEach-Object { Get-QaText $d.Html $_ }) -join '|'
Add-QaResult 'AD-DASH' '/Admin/Dashboard.aspx' 'Stats match direct SQL counts' 'Users|Lessons|Quizzes|Ingredients|Submissions|Plans|Posts' $sql "UI=$ui" $(if ($ui -eq $sql) {'PASS'} else {'FAIL'})
$top = [regex]::Matches($d.Html, '<td>([^<]+)</td><td>(\d+)</td><td>([\d.]+)</td>') | ForEach-Object { "$($_.Groups[1].Value)=$($_.Groups[2].Value)/$($_.Groups[3].Value)" }
$topSql = Invoke-QaSql "SELECT TOP 5 f.FoodName+'='+CAST(COUNT(DISTINCT i.MealPlanID) AS varchar)+'/'+FORMAT(SUM(i.Servings),'0.##') FROM MealPlanItems i JOIN FoodItems f ON f.FoodItemID=i.FoodItemID GROUP BY f.FoodItemID,f.FoodName ORDER BY COUNT(DISTINCT i.MealPlanID) DESC, SUM(i.Servings) DESC, f.FoodName"
Add-QaResult 'AD-DASH2' '/Admin/Dashboard.aspx' 'Most-used foods table matches SQL' 'top 5' ($topSql -join '; ') ($top -join '; ') $(if (($top -join ';') -eq (($topSql | ForEach-Object { [System.Net.WebUtility]::HtmlEncode($_) }) -join ';')) {'PASS'} else {'FAIL'})
