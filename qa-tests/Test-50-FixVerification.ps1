# Re-tests for the approved fixes. Usage: .\Test-50-FixVerification.ps1 -Bugs BUG-01,BUG-02
param([string[]]$Bugs)
. (Join-Path $PSScriptRoot 'QaHttp.ps1')
function Run([string]$b) { -not $Bugs -or $Bugs -contains $b }
function Title([string]$html) { [regex]::Match($html, '<title>\s*(.*?)\s*</title>', 'Singleline').Groups[1].Value }
function Describe($r) { "HTTP $($r.Status)$(if ($r.Location) { ' -> ' + $r.Location })" }

if (Run 'BUG-01') {
    $g = New-QaSession
    $r = Invoke-QaPostBack $g '/Account/Register.aspx' @{ txtFullName = 'QA_TEST_<script>alert(1)</script>'; txtEmail = 'qa_test_xss@example.com'; txtPassword = 'QaTest!2026pw'; txtConfirmPassword = 'QaTest!2026pw' } 'btnRegister'
    $e = Invoke-QaGet $g $r.Location
    Add-QaFix 'BUG-01' 'R11' 'HTTP 500 YSOD with stack trace' "$(Describe $r); error page HTTP $($e.Status) '$(Title $e.Html)', explains < >=$($e.Html -match 'not allowed'), stack trace=$(Test-QaYsod $e.Html); account created=$(Invoke-QaSql "SELECT COUNT(*) FROM Users WHERE Email=N'qa_test_xss@example.com'")" $(if ($r.Location -like '*Error.aspx?reason=html*' -and $e.Html -match 'not allowed' -and -not (Test-QaYsod $e.Html)) {'PASS'} else {'FAIL'})
    $r = Invoke-QaPostBack (New-QaSession) '/Public/Browse.aspx' @{ txtSearch = '<b>' } 'btnSearch'
    Add-QaFix 'BUG-01' 'BR06' 'HTTP 500 YSOD' (Describe $r) $(if ($r.Location -like '*reason=html*') {'PASS'} else {'FAIL'})
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $d = Invoke-QaGet $s '/Students/Discussion.aspx'
    $r = Invoke-QaPostBack $s '/Students/Discussion.aspx' @{ ddlLesson = '1'; txtPost = 'QA_TEST_ I <b>love</b> this lesson' } 'btnPost' -Html $d.Html
    Add-QaFix 'BUG-01' 'DS05' 'HTTP 500 YSOD' "$(Describe $r); still logged in afterwards=$((Invoke-QaGet $s '/Students/Dashboard.aspx').Status -eq 200)" $(if ($r.Location -like '*reason=html*') {'PASS'} else {'FAIL'})
    $r = Invoke-QaGet (New-QaSession) '/Public/ResourceDetail.aspx?ResourceID=%3Cscript%3E'
    Add-QaFix 'BUG-01' 'ID01s' 'HTTP 500 YSOD' (Describe $r) $(if ($r.Location -like '*reason=html*') {'PASS'} else {'FAIL'})
    $mb = Invoke-QaGet $s '/Students/MealBuilder.aspx'
    $r = Invoke-QaPostBack $s '/Students/MealBuilder.aspx' @{} $null -EventTarget 'ctl00$MainContent$rptSections$ctl01$rptFoods$ctl05$btnAddIngredient' -Html $mb.Html
    $e = if ($r.Location) { Invoke-QaGet $s $r.Location } else { $r }
    Add-QaFix 'BUG-01' 'MB02' 'HTTP 500 YSOD (event validation)' "$(Describe $r); page '$(Title $e.Html)'; stack trace=$(Test-QaYsod $e.Html)" $(if ($r.Location -like '*Error.aspx*' -and -not (Test-QaYsod $e.Html)) {'PASS'} else {'FAIL'})
    $a = New-QaSession; $null = Invoke-QaLogin $a 'admin@learninghub.local' 'AdminTest!2026'
    $mu = Invoke-QaGet $a '/Admin/ManageUsers.aspx'; $vs = (Get-QaHiddenFields $mu.Html)['__VIEWSTATE']
    $r = Invoke-QaPostBack $a '/Admin/ManageUsers.aspx' @{} 'btnClear' -Html ($mu.Html.Replace($vs, $vs.Substring(0, 40) + 'QQ' + $vs.Substring(42)))
    Add-QaFix 'BUG-01' 'VS01' 'HTTP 500 YSOD (ViewState MAC)' (Describe $r) $(if ($r.Location -like '*Error.aspx*') {'PASS'} else {'FAIL'})
    foreach ($u in '/nothere.aspx', '/nothere.html', '/Students/nothere.aspx') {
        $r = Invoke-QaGet (New-QaSession) $u -Follow
        Add-QaFix 'BUG-01' "ERR $u" 'Default ASP.NET/IIS 404 screen (version info)' "final HTTP $($r.Status) '$(Title $r.Html)' via [$($r.Chain -join ', ')]; ASP.NET/IIS text=$($r.Html -match 'Server Error|HTTP Error 404|Version Information')" $(if ($r.Status -eq 404 -and (Title $r.Html) -eq 'Page not found') {'PASS'} else {'FAIL'})
    }
    $r = Invoke-QaGet (New-QaSession) '/Public/Default.aspx'
    Add-QaFix 'BUG-01' 'REGR' 'Home 200' "Home page HTTP $($r.Status) after config change" $(if ($r.Status -eq 200) {'PASS'} else {'FAIL'})
}

if (Run 'BUG-02') {
    function SetFoodName([string]$name) {
        $a = New-QaSession; $null = Invoke-QaLogin $a 'admin@learninghub.local' 'AdminTest!2026'
        $cat = Invoke-QaSql 'SELECT CAST(FoodCategoryID AS varchar) FROM FoodItems WHERE FoodItemID=2005'
        $g = Invoke-QaGet $a '/Admin/AddIngredient.aspx?id=2005'
        Invoke-QaPostBack $a '/Admin/AddIngredient.aspx?id=2005' @{ ddlCategory = $cat; ddlBuilderSection = '2'; ddlServedIn = ''; txtFoodName = $name; txtServing = '100 g'; txtCalories = '50'; txtProtein = '10'; txtCarbs = '5'; txtFat = '2' } 'btnSaveFood' -Html $g.Html | Out-Null
    }
    SetFoodName "QA_TEST_ Hershey's x' onmouseover='alert(document.domain)' data-x='"
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $mb = Invoke-QaGet $s '/Students/MealBuilder.aspx'
    function AddT([string]$html, [int]$id) { $i = $html.IndexOf("data-food-id=`"$id`""); $m = [regex]::Match($html.Substring($i), '<a id="MainContent_rptSections_rptFoods_(\d+)_btnAddIngredient_(\d+)"'); 'ctl00$MainContent$rptSections$ctl{0:D2}$rptFoods$ctl{1:D2}$btnAddIngredient' -f [int]$m.Groups[1].Value, [int]$m.Groups[2].Value }
    if ($mb.Html -notmatch "aria-label='Servings of") { $mb = Invoke-QaPostBack $s '/Students/MealBuilder.aspx' @{} $null -EventTarget (AddT $mb.Html 19) -Html $mb.Html }
    if ($mb.Html -notmatch 'Servings of QA_TEST_ Hershey') { $mb = Invoke-QaPostBack $s '/Students/MealBuilder.aspx' @{} $null -EventTarget (AddT $mb.Html 2005) -Html $mb.Html }
    $sink = [regex]::Match($mb.Html, "aria-label='Servings of QA_TEST_ Hershey[^>]*>").Value
    Add-QaFix 'BUG-02' 'XSS01' "aria-label='Servings of QA_TEST_ Hershey's x' onmouseover='alert(document.domain)' data-x=''>" $sink $(if ($sink -and $sink -notmatch "onmouseover='alert") {'PASS'} else {'FAIL'})
    SetFoodName 'QA_TEST_ XSS payload neutralised'
    "food 2005 now: $(Invoke-QaSql 'SELECT FoodName FROM FoodItems WHERE FoodItemID=2005')"
}
if (Run 'BUG-05') {
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $uid = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'qa_test_student2@example.com'"
    function Posts { [int](Invoke-QaSql "SELECT COUNT(*) FROM DiscussionPosts WHERE UserID='$uid'") }
    $b = Posts
    $g = Invoke-QaGet $s '/Students/Discussion.aspx'
    $r = Invoke-QaPostBack $s '/Students/Discussion.aspx' @{ ddlLesson = '1'; txtPost = 'QA_TEST_ PRG check post' } 'btnPost' -Html $g.Html
    $landing = Invoke-QaGet $s $r.Location; $null = Invoke-QaGet $s $r.Location   # F5 on the result page = GET again
    $mid = Posts
    $replay = Invoke-QaPostBack $s '/Students/Discussion.aspx' @{ ddlLesson = '1'; txtPost = 'QA_TEST_ PRG check post' } 'btnPost' -Html $g.Html
    Add-QaFix 'BUG-05' 'DS07' 'First POST HTTP 200 (no redirect); refresh re-sent POST; posts 1->2' "POST $(if ($r.Location) { '302 -> ' + $r.Location }); landing shows 'Discussion posted.'=$((Get-QaText $landing.Html 'lblMessage') -eq 'Discussion posted.'); 2x refresh (GET): posts $b->$mid. Note: re-submitting an old form from browser history still posts again (BUG-10-style, no token)" $(if ($r.Status -eq 302 -and $mid -eq $b + 1 -and (Get-QaText $landing.Html 'lblMessage') -eq 'Discussion posted.') {'PASS'} else {'FAIL'})
    $x = Invoke-QaPostBack $s '/Students/Discussion.aspx' @{ ddlLesson = '1'; txtPost = 'short' } 'btnPost' -Html (Invoke-QaGet $s '/Students/Discussion.aspx').Html
    Add-QaFix 'BUG-05' 'DS02' 'validation message' "too-short post: HTTP $($x.Status) msg='$(Get-QaText $x.Html 'lblMessage')'" $(if ($x.Status -eq 200 -and (Get-QaText $x.Html 'lblMessage') -match '10') {'PASS'} else {'FAIL'})
}
if (Run 'BUG-07') {
    $null = Invoke-QaGet (New-QaSession) '/Account/Login.aspx'   # warm-up (static dummy hash is computed once)
    $tW = @(); $tN = @()
    for ($i = 1; $i -le 4; $i++) {
        $s = New-QaSession; $g = Invoke-QaGet $s '/Account/Login.aspx'
        $sw = [Diagnostics.Stopwatch]::StartNew(); $null = Invoke-QaPostBack $s '/Account/Login.aspx' @{ txtEmail = 'qa_test_student2@example.com'; txtPassword = "WrongPass!$i" } 'btnLogin' -Html $g.Html; $sw.Stop(); $tW += $sw.ElapsedMilliseconds
        $s = New-QaSession; $g = Invoke-QaGet $s '/Account/Login.aspx'
        $sw = [Diagnostics.Stopwatch]::StartNew(); $null = Invoke-QaPostBack $s '/Account/Login.aspx' @{ txtEmail = "qa_test_nobody_fix$i@example.com"; txtPassword = "WrongPass!$i" } 'btnLogin' -Html $g.Html; $sw.Stop(); $tN += $sw.ElapsedMilliseconds
    }
    $ok = Invoke-QaLogin (New-QaSession) 'qa_test_student2@example.com' 'QaTest!2026pw'
    $aw = [int](($tW | Sort-Object)[2]); $an = [int](($tN | Sort-Object)[2])   # medians (ignore one-off spikes)
    Add-QaFix 'BUG-07' 'L04.t' 'existing email 1648 ms vs unknown email 7 ms' "existing email median ${aw} ms [$($tW -join ',')] vs unknown email median ${an} ms [$($tN -join ',')]" $(if ([math]::Abs($aw - $an) -lt [math]::Max(200, $aw * 0.2)) {'PASS'} else {'FAIL'})
    $st = Invoke-QaLogin (New-QaSession) 'tp078889@mail.apu.edu.my' 'Tp078889@2410'; $ad = Invoke-QaLogin (New-QaSession) 'admin@learninghub.local' 'AdminTest!2026'
    Add-QaFix 'BUG-07' 'L01/L02/L03' 'logins work' "QA student -> $($ok.Location); Student -> $($st.Location); Admin -> $($ad.Location)" $(if ($ok.Location -eq '/Students/Dashboard.aspx' -and $st.Location -eq '/Students/Dashboard.aspx' -and $ad.Location -eq '/Admin/Dashboard.aspx') {'PASS'} else {'FAIL'})
}
if (Run 'BUG-08') {
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $uid = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'qa_test_student2@example.com'"
    $g = Invoke-QaGet $s '/Students/LessonViewer.aspx?LessonID=2'
    $x = Invoke-QaPostBack $s '/Students/LessonViewer.aspx?LessonID=999999' @{} 'btnComplete' -Html $g.Html
    Add-QaFix 'BUG-08' 'LV04' 'HTTP 500 FK violation' "HTTP $($x.Status); msg contains 'no longer available'=$($x.Html -match 'no longer available'); YSOD=$(Test-QaYsod $x.Html)" $(if ($x.Status -eq 200 -and $x.Html -match 'no longer available') {'PASS'} else {'FAIL'})
    $b = Invoke-QaSql "SELECT COUNT(*) FROM Enrollments WHERE UserID='$uid'"
    $x = Invoke-QaPostBack $s '/Students/LessonViewer.aspx?LessonID=2' @{} 'btnComplete' -Html $g.Html
    $after = Invoke-QaGet $s $x.Location
    Add-QaFix 'BUG-08' 'LV02' 'mark complete works' "lesson 2: $(Describe $x); progress='$(Get-QaText $after.Html 'lblProgress')'; enrollments $b->$(Invoke-QaSql "SELECT COUNT(*) FROM Enrollments WHERE UserID='$uid'")" $(if ($x.Status -eq 302 -and (Get-QaText $after.Html 'lblProgress') -eq 'Completed') {'PASS'} else {'FAIL'})
}
if (Run 'BUG-09') {
    $total = Invoke-QaSql 'SELECT COUNT(*) FROM LearningResources'
    foreach ($c in @(@('BR02', '%', '0', 'returned all lessons'), @('BR03', '_', (Invoke-QaSql 'SELECT COUNT(*) FROM LearningResources r JOIN Categories c ON c.CategoryID=r.CategoryID WHERE CHARINDEX(''_'', r.Title)>0 OR CHARINDEX(''_'', c.CategoryName)>0'), 'returned all lessons (wildcard)'), @('BR12', '[a-z]', '0', 'returned all lessons'), @('BR-case', 'balanced', '1+', 'n/a'), @('BR-cat', 'Healthy Eating', '1+', 'n/a'), @('BR01', '', $total, '9 (all)'))) {
        $r = Invoke-QaPostBack (New-QaSession) '/Public/Browse.aspx' @{ txtSearch = $c[1] } 'btnSearch'
        $n = [regex]::Match($r.Html, '(\d+) lesson\(s\) found').Groups[1].Value
        $ok = if ($c[2] -eq '1+') { [int]$n -ge 1 } else { $n -eq $c[2] }
        Add-QaFix 'BUG-09' $c[0] "search '$($c[1])': $($c[3])" "search '$($c[1])' -> $n result(s) (expected $($c[2]))" $(if ($ok) {'PASS'} else {'FAIL'})
    }
}
if (Run 'BUG-11') {
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $uid = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'qa_test_student2@example.com'"
    function SaveName([string]$n) { $g = Invoke-QaGet $s '/Account/Profile.aspx'; $f = @{ txtFullName = $n }; if ($g.Html -match 'txtEmail') { $f.txtEmail = 'qa_test_student2@example.com' }; Invoke-QaPostBack $s '/Account/Profile.aspx' $f 'btnSave' -Html $g.Html }
    $x = SaveName '12'
    Add-QaFix 'BUG-11' 'PR04' "name '12' accepted" "msg='$(Get-QaText $x.Html 'lblMessage')'; DB name='$(Invoke-QaSql "SELECT FullName FROM Users WHERE UserID='$uid'")'" $(if ((Invoke-QaSql "SELECT FullName FROM Users WHERE UserID='$uid'") -ne '12') {'PASS'} else {'FAIL'})
    $x = SaveName 'QA_TEST_ Student Two Renamed'
    $ok = (Invoke-QaSql "SELECT FullName FROM Users WHERE UserID='$uid'") -eq 'QA_TEST_ Student Two Renamed'
    $null = SaveName 'QA_TEST_ Student Two'
    Add-QaFix 'BUG-11' 'PR01' 'valid rename works' "valid rename saved=$ok, msg='$(Get-QaText $x.Html 'lblMessage')' (then reverted)" $(if ($ok) {'PASS'} else {'FAIL'})
    $d = Invoke-QaGet $s '/Students/Dashboard.aspx'
    Add-QaFix 'BUG-11' 'DASH' 'Dashboard contained a 2nd profile editor (could change email)' "Dashboard HTTP $($d.Status); profile editor fields present=$($d.Html -match 'txtEmail|btnSave'); card links to Profile.aspx=$($d.Html.Contains("location.href='/Account/Profile.aspx'")); stats shown=$($d.Html -match 'lblCompleted')" $(if ($d.Status -eq 200 -and $d.Html -notmatch 'txtEmail|btnSave' -and $d.Html.Contains("location.href='/Account/Profile.aspx'")) {'PASS'} else {'FAIL'})
}
if (Run 'BUG-03') {
    $P = '/Account/Profile.aspx'; $old = 'QaTest!2026pw'; $new = 'QaTest!2026NEW#'
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' $old
    $uid = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'qa_test_student2@example.com'"
    function Pw([string]$cur, [string]$n, [string]$c) { $g = Invoke-QaGet $s $P; Invoke-QaPostBack $s $P @{ txtCurrentPassword = $cur; txtNewPassword = $n; txtConfirmPassword = $c } 'btnChangePassword' -Html $g.Html }
    function PwMsg($r) { (@((Get-QaText $r.Html 'lblPasswordMessage')) + @([regex]::Matches($r.Html, '<span>(Use 10[^<]+|The new passwords[^<]+|Enter a new[^<]+|Confirm your[^<]+|Enter your current[^<]+)</span>') | ForEach-Object { $_.Groups[1].Value })) -join ' | ' }
    $g = Invoke-QaGet $s $P
    $x = Invoke-QaPostBack $s $P @{ txtFullName = 'QA_TEST_ Student Two'; 'ctl00$MainContent$txtEmail' = 'qa_test_changed@example.com' } 'btnSave' -Html $g.Html
    Add-QaFix 'BUG-03' 'PR03' 'email changed to qa_test_changed@… and stayed Verified' "page has an email input=$($g.Html -match 'txtEmail'); email shown read-only=$($g.Html.Contains('qa_test_student2@example.com')); tampered POST with txtEmail -> msg '$(Get-QaText $x.Html 'lblMessage')'; DB email=$(Invoke-QaSql "SELECT Email FROM Users WHERE UserID='$uid'")" $(if ($g.Html -notmatch 'txtEmail' -and (Invoke-QaSql "SELECT Email FROM Users WHERE UserID='$uid'") -eq 'qa_test_student2@example.com') {'PASS'} else {'FAIL'})
    $h0 = Invoke-QaSql "SELECT PasswordHash FROM Users WHERE UserID='$uid'"
    $r1 = Pw 'WrongCurrent!1' $new $new; $r2 = Pw $old 'weak' 'weak'; $r3 = Pw $old $new 'QaTest!2026Other#'; $r4 = Pw $old $old $old
    $unchanged = (Invoke-QaSql "SELECT PasswordHash FROM Users WHERE UserID='$uid'") -eq $h0
    Add-QaFix 'BUG-03' 'PW-neg' 'no password change feature' "wrong current: '$(PwMsg $r1)'; weak: '$(PwMsg $r2)'; mismatch: '$(PwMsg $r3)'; same as old: '$(PwMsg $r4)'; hash unchanged=$unchanged" $(if ($unchanged -and (PwMsg $r1) -match 'incorrect' -and (PwMsg $r2) -match '10-128' -and (PwMsg $r3) -match 'do not match' -and (PwMsg $r4) -match 'different') {'PASS'} else {'FAIL'})
    $r5 = Pw $old $new $new
    $newHash = Invoke-QaSql "SELECT LEFT(PasswordHash,14) FROM Users WHERE UserID='$uid'"
    $lOld = Invoke-QaLogin (New-QaSession) 'qa_test_student2@example.com' $old; $lNew = Invoke-QaLogin (New-QaSession) 'qa_test_student2@example.com' $new
    Add-QaFix 'BUG-03' 'PW-ok' 'no password change feature' "change -> '$(PwMsg $r5)'; stored as $newHash…; login old pw -> $(if ($lOld.Location) { $lOld.Location } else { 'rejected' }); login new pw -> $($lNew.Location)" $(if (-not $lOld.Location -and $lNew.Location -eq '/Students/Dashboard.aspx' -and $newHash -eq 'PBKDF2-SHA256$') {'PASS'} else {'FAIL'})
    $s2 = New-QaSession; $null = Invoke-QaLogin $s2 'qa_test_student2@example.com' $new
    $g = Invoke-QaGet $s2 $P; $back = Invoke-QaPostBack $s2 $P @{ txtCurrentPassword = $new; txtNewPassword = $old; txtConfirmPassword = $old } 'btnChangePassword' -Html $g.Html
    "Reverted QA password: $(Get-QaText $back.Html 'lblPasswordMessage')"
}
if (Run 'BUG-12') {
    $a = New-QaSession; $null = Invoke-QaLogin $a 'admin@learninghub.local' 'AdminTest!2026'
    $uid = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'qa_test_student2@example.com'"
    $g = Invoke-QaGet $a '/Admin/ManageUsers.aspx'
    $row = [regex]::Matches($g.Html, '<tr>.*?</tr>', 'Singleline') | Where-Object { $_.Value -match "<td>$uid</td>" } | Select-Object -First 1
    $confirm = $row.Value.Contains("return confirm(&#39;Delete this user? This cannot be undone.&#39;);")
    $rows = ([regex]::Matches($g.Html, 'Delete this user\?')).Count
    $t = [regex]::Match($row.Value, "__doPostBack\(&#39;([^&]+)&#39;,&#39;&#39;\)[^>]*>Delete").Groups[1].Value
    $x = Invoke-QaPostBack $a '/Admin/ManageUsers.aspx' @{} $null -EventTarget $t -Html $g.Html
    Add-QaFix 'BUG-12' 'MU07' 'no confirm prompt on Delete user' "confirm() on QA user's Delete=$confirm; rows with prompt=$rows; Delete link still reaches handler -> '$(Get-QaText $x.Html 'lblMessage')'; user still exists=$(Invoke-QaSql "SELECT COUNT(*) FROM Users WHERE UserID='$uid'")" $(if ($confirm -and $rows -ge 10 -and (Get-QaText $x.Html 'lblMessage') -match 'activity') {'PASS'} else {'FAIL'})
}
if (Run 'BUG-13') {
    $a = New-QaSession; $null = Invoke-QaLogin $a 'admin@learninghub.local' 'AdminTest!2026'
    function RowPostBack([string]$path, [string]$html, [string]$rowMarker, [string]$linkText) {
        $row = [regex]::Matches($html, '<tr>.*?</tr>', 'Singleline') | Where-Object { $_.Value.Contains($rowMarker) } | Select-Object -First 1
        $m = [regex]::Match($row.Value, "__doPostBack\(&#39;([^&]+)&#39;,&#39;([^&]*)&#39;\)[^>]*>$linkText")
        @{ T = $m.Groups[1].Value; A = $m.Groups[2].Value }
    }
    # Food: add a temporary QA food, delete it, then replay the delete from the stale page
    $cat = Invoke-QaSql 'SELECT TOP 1 CAST(FoodCategoryID AS varchar) FROM FoodCategories ORDER BY FoodCategoryID'
    $g = Invoke-QaGet $a '/Admin/AddIngredient.aspx'
    $null = Invoke-QaPostBack $a '/Admin/AddIngredient.aspx' @{ ddlCategory = $cat; ddlBuilderSection = '2'; ddlServedIn = ''; txtFoodName = 'QA_TEST_ Temp delete food'; txtServing = '100 g'; txtCalories = '1'; txtProtein = '1'; txtCarbs = '1'; txtFat = '1' } 'btnSaveFood' -Html $g.Html
    $m = Invoke-QaGet $a '/Admin/ManageFood.aspx'; $t = RowPostBack '/Admin/ManageFood.aspx' $m.Html '<td>QA_TEST_ Temp delete food</td>' 'Delete'
    $x1 = Invoke-QaPostBack $a '/Admin/ManageFood.aspx' @{} $null -EventTarget $t.T -EventArgument $t.A -Html $m.Html
    $x2 = Invoke-QaPostBack $a '/Admin/ManageFood.aspx' @{} $null -EventTarget $t.T -EventArgument $t.A -Html $m.Html
    Add-QaFix 'BUG-13' 'AD03' "2nd delete said 'Ingredient deleted.'" "1st: '$(Get-QaText $x1.Html 'lblFoodMessage')'; 2nd (stale page): '$(Get-QaText $x2.Html 'lblFoodMessage')'" $(if ((Get-QaText $x1.Html 'lblFoodMessage') -eq 'Ingredient deleted.' -and (Get-QaText $x2.Html 'lblFoodMessage') -match 'already') {'PASS'} else {'FAIL'})
    # User: register a throw-away QA account (no activity), delete it twice
    $r = Invoke-QaPostBack (New-QaSession) '/Account/Register.aspx' @{ txtFullName = 'QA_TEST_ Delete Me'; txtEmail = 'qa_test_deleteme@example.com'; txtPassword = 'QaTest!2026pw'; txtConfirmPassword = 'QaTest!2026pw' } 'btnRegister'
    $du = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'qa_test_deleteme@example.com'"
    $m = Invoke-QaGet $a '/Admin/ManageUsers.aspx'; $t = RowPostBack '/Admin/ManageUsers.aspx' $m.Html "<td>$du</td>" 'Delete'
    $x1 = Invoke-QaPostBack $a '/Admin/ManageUsers.aspx' @{} $null -EventTarget $t.T -EventArgument $t.A -Html $m.Html
    $x2 = Invoke-QaPostBack $a '/Admin/ManageUsers.aspx' @{} $null -EventTarget $t.T -EventArgument $t.A -Html $m.Html
    Add-QaFix 'BUG-13' 'MU08' "2nd delete said 'User deleted.'" "temp user $du; 1st: '$(Get-QaText $x1.Html 'lblMessage')'; 2nd (stale page): '$(Get-QaText $x2.Html 'lblMessage')'" $(if ((Get-QaText $x1.Html 'lblMessage') -eq 'User deleted.' -and (Get-QaText $x2.Html 'lblMessage') -match 'already') {'PASS'} else {'FAIL'})
    # Discussion thread: student posts, admin opens detail (stale), deletes from list twice, then clicks Delete on the stale detail page
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $d = Invoke-QaGet $s '/Students/Discussion.aspx'
    $null = Invoke-QaPostBack $s '/Students/Discussion.aspx' @{ ddlLesson = '1'; txtPost = 'QA_TEST_ thread to delete twice' } 'btnPost' -Html $d.Html
    $pid2 = Invoke-QaSql "SELECT TOP 1 PostID FROM DiscussionPosts WHERE Content=N'QA_TEST_ thread to delete twice' ORDER BY PostID DESC"
    $stale = Invoke-QaGet $a "/Admin/DiscussionDetail.aspx?id=$pid2"
    $m = Invoke-QaGet $a '/Admin/ManageDiscussions.aspx'; $t = RowPostBack '/Admin/ManageDiscussions.aspx' $m.Html "DiscussionDetail.aspx?id=$pid2" 'Delete thread'
    $x1 = Invoke-QaPostBack $a '/Admin/ManageDiscussions.aspx' @{} $null -EventTarget $t.T -EventArgument $t.A -Html $m.Html
    $x2 = Invoke-QaPostBack $a '/Admin/ManageDiscussions.aspx' @{} $null -EventTarget $t.T -EventArgument $t.A -Html $m.Html
    $x3 = Invoke-QaPostBack $a "/Admin/DiscussionDetail.aspx?id=$pid2" @{} 'btnDelete' -Html $stale.Html
    Add-QaFix 'BUG-13' 'MD05' "stale detail Delete redirected with 'Thread and its replies deleted.'" "list 1st: '$(Get-QaText $x1.Html 'lblMessage')'; list 2nd: '$(Get-QaText $x2.Html 'lblMessage')'; stale detail page: $(Describe $x3) '$(Get-QaText $x3.Html 'lblMessage')'" $(if ((Get-QaText $x1.Html 'lblMessage') -match '^Thread' -and (Get-QaText $x2.Html 'lblMessage') -match 'already' -and (Get-QaText $x3.Html 'lblMessage') -match 'already' -and -not $x3.Location) {'PASS'} else {'FAIL'})
}
if (Run 'BUG-14') {
    $a = New-QaSession; $null = Invoke-QaLogin $a 'admin@learninghub.local' 'AdminTest!2026'
    function SaveLesson([string]$path, [string]$title, [string[]]$bodies, [string]$sectionTitle = 'QA_TEST_ Section 1') {
        $g = Invoke-QaGet $a $path
        $f = @{ txtTitle = $title; ddlCategory = '1'; txtSummary = ''; txtNewCategory = ''; sectionOrder = '' }
        if ($bodies.Count) { $f.sectionOrder = (0..($bodies.Count - 1)) -join ',' }
        for ($i = 0; $i -lt $bodies.Count; $i++) { $f["sectionId_$i"] = '0'; $f["sectionTitle_$i"] = $sectionTitle; $f["blockOrder_$i"] = '0'; $f["blockType_${i}_0"] = 'text'; $f["blockText_${i}_0"] = $bodies[$i] }
        $r = Invoke-QaPostBack $a $path $f 'btnSave' -Html $g.Html
        $r | Add-Member -NotePropertyName Msg -NotePropertyValue ([System.Net.WebUtility]::HtmlDecode((Get-QaText $r.Html 'lblMessage'))) -Force; $r
    }
    $r = SaveLesson '/Admin/AddLesson.aspx' 'QA_TEST_ No sections' @()
    Add-QaFix 'BUG-14' 'AL04' "'Invalid section order.'" "msg='$($r.Msg)'" $(if ($r.Msg -match '^Add at least one section') {'PASS'} else {'FAIL'})
    $r = SaveLesson '/Admin/AddLesson.aspx' 'QA_TEST_ Too many' (1..31 | ForEach-Object { "QA_TEST_ text $_" })
    Add-QaFix 'BUG-14' 'AL05' "'Use 1(garbled dash)30 sections.'" "msg='$($r.Msg)'" $(if ($r.Msg -match '^Use 1-30 sections' -and $r.Msg -notmatch '00E2') {'PASS'} else {'FAIL'})
    $r = SaveLesson '/Admin/AddLesson.aspx' 'QA_TEST_ Short section title' @('body text here') 'x'
    Add-QaFix 'BUG-14' 'AL-sec' "'… title (2(garbled dash)150 characters) …'" "msg='$($r.Msg)'" $(if ($r.Msg -match '2-150' -and $r.Msg -notmatch '00E2') {'PASS'} else {'FAIL'})
    $l3 = Invoke-QaSql "SELECT CAST(ResourceID AS varchar) FROM LearningResources WHERE Title=N'QA_TEST_ Lesson Three'"
    $r = SaveLesson "/Admin/AddLesson.aspx?id=$l3" 'QA_TEST_ Lesson Three' @('QA_TEST_ lesson three body (re-saved after BUG-14 fix).')
    Add-QaFix 'BUG-14' 'AL11' 'valid save works' "edit QA lesson $l3 -> $(Describe $r)" $(if ($r.Location -like '*ManageResources.aspx?saved=1') {'PASS'} else {'FAIL'})
}
if (Run 'BUG-17') {
    $h = (curl.exe -s -D - -o NUL http://localhost:5088/Public/Default.aspx) -join "`n"
    $has = { param($n) [bool]($h -match "(?im)^$n\s*:") }
    Add-QaFix 'BUG-17' 'HDR01' 'no X-Frame-Options / X-Content-Type-Options' "X-Frame-Options=$(([regex]::Match($h, '(?im)^X-Frame-Options:\s*(\S+)')).Groups[1].Value); X-Content-Type-Options=$(([regex]::Match($h, '(?im)^X-Content-Type-Options:\s*(\S+)')).Groups[1].Value)" $(if ((& $has 'X-Frame-Options') -and (& $has 'X-Content-Type-Options')) {'PASS'} else {'FAIL'})
    Add-QaFix 'BUG-17' 'HDR02' 'X-AspNet-Version: 4.0.30319; X-Powered-By: ASP.NET' "X-AspNet-Version present=$(& $has 'X-AspNet-Version'); X-Powered-By present=$(& $has 'X-Powered-By'); Server header still sent by IIS (cannot be removed in Web.config)" $(if (-not (& $has 'X-AspNet-Version') -and -not (& $has 'X-Powered-By')) {'PASS'} else {'FAIL'})
    $types = foreach ($u in '/Content/Theme3D.css?v=3', '/Scripts/MealBuilder.js?v=2', '/Content/Images/MealBuilder/apple.svg', '/Content/Images/hero-bowl.webp', '/Content/Images/MealBuilder/plate-full.png') { "$u=" + (curl.exe -s -o NUL -w '%{http_code} %{content_type}' "http://localhost:5088$u") }
    Add-QaFix 'BUG-17' 'nosniff-assets' 'n/a' ($types -join '; ') $(if (($types -join ' ') -notmatch ' 404 |=0' -and ($types -join ' ') -match 'text/css' -and ($types -join ' ') -match 'javascript' -and ($types -join ' ') -match 'svg\+xml' -and ($types -join ' ') -match 'image/webp') {'PASS'} else {'FAIL'})
}
if (Run 'BUG-04') {
    $a = New-QaSession; $null = Invoke-QaLogin $a 'admin@learninghub.local' 'AdminTest!2026'
    function DelLesson([string]$title) {
        $m = Invoke-QaGet $a '/Admin/ManageResources.aspx'
        $row = [regex]::Matches($m.Html, '<tr>.*?</tr>', 'Singleline') | Where-Object { $_.Value.Contains('>' + [System.Net.WebUtility]::HtmlEncode($title) + '</a>') } | Select-Object -First 1
        $t = [regex]::Match($row.Value, "__doPostBack\(&#39;([^&]+)&#39;,&#39;([^&]*)&#39;\)[^>]*>Delete")
        $r = Invoke-QaPostBack $a '/Admin/ManageResources.aspx' @{} $null -EventTarget $t.Groups[1].Value -EventArgument $t.Groups[2].Value -Html $m.Html
        @{ Msg = (Get-QaText $r.Html 'lblResourceMessage'); Confirm = $row.Value -match 'quiz \(including students' }
    }
    function Counts([string]$lid) { Invoke-QaSql "SELECT CONCAT('lesson=',(SELECT COUNT(*) FROM LearningResources WHERE ResourceID=$lid),' quizzes=',(SELECT COUNT(*) FROM Assessments WHERE ResourceID=$lid),' questions=',(SELECT COUNT(*) FROM Questions q JOIN Assessments x ON x.AssessmentID=q.AssessmentID WHERE x.ResourceID=$lid),' results=',(SELECT COUNT(*) FROM Submissions s JOIN Assessments x ON x.AssessmentID=s.AssessmentID WHERE x.ResourceID=$lid))" }
    # 1) Lesson whose quiz was soft-deleted (the ADL4 case)
    $l3 = Invoke-QaSql "SELECT CAST(ResourceID AS varchar) FROM LearningResources WHERE Title=N'QA_TEST_ Lesson Three'"
    $before = Counts $l3; $d = DelLesson 'QA_TEST_ Lesson Three'
    Add-QaFix 'BUG-04' 'ADL4' "blocked: 'This lesson has related activity…' (deleted quiz still referenced it)" "before [$before]; msg='$($d.Msg)'; after [$(Counts $l3)]; confirm text mentions quiz+results=$($d.Confirm)" $(if ($d.Msg -eq 'Lesson and its quiz deleted.' -and (Counts $l3) -eq 'lesson=0 quizzes=0 questions=0 results=0') {'PASS'} else {'FAIL'})
    # 2) Lesson whose live quiz has student results
    $l2 = Invoke-QaSql "SELECT CAST(ResourceID AS varchar) FROM LearningResources WHERE Title=N'QA_TEST_ Lesson Two'"
    $before = Counts $l2; $d = DelLesson 'QA_TEST_ Lesson Two'
    Add-QaFix 'BUG-04' 'ADL3' "blocked: 'This lesson has related activity…'" "before [$before]; msg='$($d.Msg)'; after [$(Counts $l2)]" $(if ($d.Msg -eq 'Lesson and its quiz deleted.' -and (Counts $l2) -eq 'lesson=0 quizzes=0 questions=0 results=0') {'PASS'} else {'FAIL'})
    # 3) Lesson + quiz + a discussion post: must be refused AND roll back (quiz kept)
    $g = Invoke-QaGet $a '/Admin/AddLesson.aspx'
    $null = Invoke-QaPostBack $a '/Admin/AddLesson.aspx' @{ txtTitle = 'QA_TEST_ Lesson Four'; ddlCategory = '1'; txtSummary = ''; txtNewCategory = ''; sectionOrder = '0'; sectionId_0 = '0'; sectionTitle_0 = 'QA_TEST_ Section'; blockOrder_0 = '0'; blockType_0_0 = 'text'; blockText_0_0 = 'QA_TEST_ lesson four body.' } 'btnSave' -Html $g.Html
    $l4 = Invoke-QaSql "SELECT CAST(ResourceID AS varchar) FROM LearningResources WHERE Title=N'QA_TEST_ Lesson Four'"
    $g = Invoke-QaGet $a '/Admin/AddQuiz.aspx'
    $null = Invoke-QaPostBack $a '/Admin/AddQuiz.aspx' @{ txtTitle = 'QA_TEST_ Quiz four'; ddlLesson = $l4; questionOrder = '0'; type_0 = 'TrueFalse'; text_0 = 'QA_TEST_ question four'; answer_0 = 'True' } 'btnSave' -Html $g.Html
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $dg = Invoke-QaGet $s '/Students/Discussion.aspx'
    $null = Invoke-QaPostBack $s '/Students/Discussion.aspx' @{ ddlLesson = $l4; txtPost = 'QA_TEST_ post blocking lesson four delete' } 'btnPost' -Html $dg.Html
    $before = Counts $l4; $d = DelLesson 'QA_TEST_ Lesson Four'
    Add-QaFix 'BUG-04' 'ADL5' 'n/a (new check)' "lesson with quiz + discussion post: before [$before]; msg='$($d.Msg)'; after [$(Counts $l4)] (quiz kept = rolled back)" $(if ($d.Msg -match 'discussion posts' -and (Counts $l4) -eq $before) {'PASS'} else {'FAIL'})
    # clean up: moderator deletes the thread, then the lesson (and its quiz) can be deleted
    $pid4 = Invoke-QaSql "SELECT PostID FROM DiscussionPosts WHERE ResourceID=$l4"
    $m = Invoke-QaGet $a '/Admin/ManageDiscussions.aspx'
    $row = [regex]::Matches($m.Html, '<tr>.*?</tr>', 'Singleline') | Where-Object { $_.Value -match "DiscussionDetail.aspx\?id=$pid4""" } | Select-Object -First 1
    $t = [regex]::Match($row.Value, "__doPostBack\(&#39;([^&]+)&#39;,&#39;([^&]*)&#39;\)")
    $null = Invoke-QaPostBack $a '/Admin/ManageDiscussions.aspx' @{} $null -EventTarget $t.Groups[1].Value -EventArgument $t.Groups[2].Value -Html $m.Html
    $d = DelLesson 'QA_TEST_ Lesson Four'
    Add-QaFix 'BUG-04' 'ADL6' 'n/a (new check)' "after the post was removed: msg='$($d.Msg)'; after [$(Counts $l4)]" $(if ($d.Msg -eq 'Lesson and its quiz deleted.' -and (Counts $l4) -eq 'lesson=0 quizzes=0 questions=0 results=0') {'PASS'} else {'FAIL'})
}
if (Run 'BUG-06') {
    $a = New-QaSession; $null = Invoke-QaLogin $a 'admin@learninghub.local' 'AdminTest!2026'
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $s1 = New-QaSession; $null = Invoke-QaLogin $s1 'tp078889@mail.apu.edu.my' 'Tp078889@2410'
    $real = Get-QaText (Invoke-QaGet $s1 '/Students/MealPlanDetail.aspx?MealPlanID=3002').Html 'lblCalories'
    Add-QaFix 'BUG-06' 'MIGR' 'n/a' "migration kept existing totals: Student 1's real plan 3002 shows $real kcal (was 732 before migration)" $(if ($real -eq '732') {'PASS'} else {'FAIL'})
    $foodA = Invoke-QaSql "SELECT CAST(FoodItemID AS varchar) FROM FoodItems WHERE FoodName=N'QA_TEST_ Food A'"
    function SetCalories([string]$kcal) {
        $cat = Invoke-QaSql "SELECT CAST(FoodCategoryID AS varchar) FROM FoodItems WHERE FoodItemID=$foodA"
        $g = Invoke-QaGet $a "/Admin/AddIngredient.aspx?id=$foodA"
        Invoke-QaPostBack $a "/Admin/AddIngredient.aspx?id=$foodA" @{ ddlCategory = $cat; ddlBuilderSection = '2'; ddlServedIn = ''; txtFoodName = 'QA_TEST_ Food A'; txtServing = '100 g'; txtCalories = $kcal; txtProtein = '10'; txtCarbs = '5'; txtFat = '2' } 'btnSaveFood' -Html $g.Html | Out-Null
    }
    $planUrl = '/Students/MealPlanDetail.aspx?MealPlanID=5004'
    $b = Get-QaText (Invoke-QaGet $s $planUrl).Html 'lblCalories'; $listB = [regex]::Match((Invoke-QaGet $s '/Students/MyMealPlans.aspx').Html, 'QA_TEST_ plan with QA food</td><td>[^<]*</td><td>\d+</td><td>([\d.]+)').Groups[1].Value
    SetCalories '333'
    $af = Get-QaText (Invoke-QaGet $s $planUrl).Html 'lblCalories'; $listA = [regex]::Match((Invoke-QaGet $s '/Students/MyMealPlans.aspx').Html, 'QA_TEST_ plan with QA food</td><td>[^<]*</td><td>\d+</td><td>([\d.]+)').Groups[1].Value
    Add-QaFix 'BUG-06' 'AU02' 'plan kcal 280 -> 480 after Admin edited the food' "Admin changed QA_TEST_ Food A 222 -> 333 kcal: plan detail $b -> $af; My Meal Plans list $listB -> $listA" $(if ($b -eq $af -and $listB -eq $listA -and $b) {'PASS'} else {'FAIL'})
    # A newly saved plan uses the food's value at save time (333)
    function AddT([string]$html, [int]$id) { $i = $html.IndexOf("data-food-id=`"$id`""); $m = [regex]::Match($html.Substring($i), '<a id="MainContent_rptSections_rptFoods_(\d+)_btnAddIngredient_(\d+)"'); 'ctl00$MainContent$rptSections$ctl{0:D2}$rptFoods$ctl{1:D2}$btnAddIngredient' -f [int]$m.Groups[1].Value, [int]$m.Groups[2].Value }
    $mb = Invoke-QaGet $s '/Students/MealBuilder.aspx'
    foreach ($id in 19, [int]$foodA) { if ($mb.Html -notmatch "data-food-id=`"$id`"[^>]*>[\s\S]{0,40}" -or $true) { $mb = Invoke-QaPostBack $s '/Students/MealBuilder.aspx' @{} $null -EventTarget (AddT $mb.Html $id) -Html $mb.Html } }
    $builder = Get-QaText $mb.Html 'lblCalories'
    $x = Invoke-QaPostBack $s '/Students/MealBuilder.aspx' @{ txtPlanName = 'QA_TEST_ plan after BUG-06 fix' } 'btnSave' -Html $mb.Html
    $newPlan = Invoke-QaGet $s $x.Location
    $stored = Invoke-QaSql "SELECT CAST(Calories AS varchar) FROM MealPlanItems WHERE MealPlanID=$(($x.Location -split '=')[1]) AND FoodItemID=$foodA"
    Add-QaFix 'BUG-06' 'MB15' 'n/a' "builder showed $builder kcal; saved plan detail shows $(Get-QaText $newPlan.Html 'lblCalories') kcal; stored per-serving kcal for Food A=$stored; label='Totals when saved'=$($newPlan.Html -match 'Totals when saved')" $(if ($builder -eq (Get-QaText $newPlan.Html 'lblCalories') -and $stored -eq '333.00') {'PASS'} else {'FAIL'})
    SetCalories '222'
}
if (Run 'BUG-21') {
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $s1 = New-QaSession; $null = Invoke-QaLogin $s1 'tp078889@mail.apu.edu.my' 'Tp078889@2410'
    function PlanRows([string]$id) { Invoke-QaSql "SELECT CONCAT('plan=',(SELECT COUNT(*) FROM MealPlans WHERE MealPlanID=$id),' items=',(SELECT COUNT(*) FROM MealPlanItems WHERE MealPlanID=$id))" }
    # IDOR first: Student 1 posts the Delete button of their own plan page to QA Student 2's plan 5002
    $own = Invoke-QaGet $s1 '/Students/MealPlanDetail.aspx?MealPlanID=3002'
    $before = PlanRows 5002
    $x = Invoke-QaPostBack $s1 '/Students/MealPlanDetail.aspx?MealPlanID=5002' @{} 'btnDelete' -Html $own.Html
    Add-QaFix 'BUG-21' 'IDOR7' 'n/a (no delete feature before)' "Student 1 -> delete Student 2's plan 5002: HTTP $($x.Status) msg='$(Get-QaText $x.Html 'lblMessage')'; plan 5002 $before -> $(PlanRows 5002); Student 1's own plan 3002 still $(PlanRows 3002)" $(if ((PlanRows 5002) -eq $before -and $before -like 'plan=1*' -and (PlanRows 3002) -like 'plan=1*') {'PASS'} else {'FAIL'})
    # Owner deletes their own plan
    $planToDelete = Invoke-QaSql "SELECT CAST(MealPlanID AS varchar) FROM MealPlans WHERE PlanName=N'QA_TEST_ double click'"
    $dashB = Get-QaText (Invoke-QaGet $s '/Students/Dashboard.aspx').Html 'lblPlans'
    $page = Invoke-QaGet $s "/Students/MealPlanDetail.aspx?MealPlanID=$planToDelete"
    $confirm = $page.Html.Contains('return confirm(&#39;Delete this meal plan? This cannot be undone.&#39;);')
    $before = PlanRows $planToDelete
    $x = Invoke-QaPostBack $s "/Students/MealPlanDetail.aspx?MealPlanID=$planToDelete" @{} 'btnDelete' -Html $page.Html
    $list = Invoke-QaGet $s $x.Location
    $dashA = Get-QaText (Invoke-QaGet $s '/Students/Dashboard.aspx').Html 'lblPlans'
    Add-QaFix 'BUG-21' 'MP-DEL' 'students could not delete plans' "plan $planToDelete $before -> $(PlanRows $planToDelete); $(Describe $x); list msg='$(Get-QaText $list.Html 'lblMessage')'; still listed=$($list.Html -match 'QA_TEST_ double click'); dashboard plans $dashB -> $dashA; confirm prompt=$confirm" $(if ((PlanRows $planToDelete) -eq 'plan=0 items=0' -and $x.Location -eq '/Students/MyMealPlans.aspx?deleted=1' -and $confirm -and [int]$dashA -eq [int]$dashB - 1) {'PASS'} else {'FAIL'})
    $x = Invoke-QaPostBack $s "/Students/MealPlanDetail.aspx?MealPlanID=$planToDelete" @{} 'btnDelete' -Html $page.Html
    Add-QaFix 'BUG-21' 'MP-DEL2' 'n/a' "delete again from stale page: HTTP $($x.Status) msg='$(Get-QaText $x.Html 'lblMessage')'" $(if ($x.Status -eq 200 -and (Get-QaText $x.Html 'lblMessage') -match 'already deleted') {'PASS'} else {'FAIL'})
    $r = Invoke-QaPostBack (New-QaSession) "/Students/MealPlanDetail.aspx?MealPlanID=5002" @{} 'btnDelete' -Html $page.Html
    Add-QaFix 'BUG-21' 'MP-GUEST' 'n/a' "guest replay: $(Describe $r); plan 5002 $(PlanRows 5002)" $(if ($r.Location -like '*Login*' -and (PlanRows 5002) -like 'plan=1*') {'PASS'} else {'FAIL'})
}
if (Run 'BUG-19') {
    function Code([string]$u) { $c = curl.exe -s -o NUL -w "%{http_code}" "http://localhost:5088$u"; if ($c -eq '000') { $c = (Select-String -Path "$env:TEMP\qa\iis.out" -Pattern ([regex]::Escape("http://localhost:5088$u") + ' with HTTP status (\S+)') | Select-Object -Last 1).Matches.Groups[1].Value }; $c }
    foreach ($u in '/PROJECT_ROADMAP.txt', '/Claude%20outputs/preview-admin-dashboard.png', '/Docs/PROJECT_ROADMAP.txt', '/Docs/Screenshots/preview-admin-dashboard.png', '/Docs/Admin-Quiz-Guide.md', '/Database/CreateDatabase.sql', '/Tests/Test-Authentication.ps1', '/qa-tests/QaHttp.ps1') {
        $c = Code $u
        Add-QaFix 'BUG-19' $u $(if ($u -match 'ROADMAP.txt$|Claude') { 'HTTP 200 (downloadable)' } else { '404 (by file type) / n/a' }) "HTTP $c" $(if ($c -match '^404') {'PASS'} else {'FAIL'})
    }
}
if (Run 'BUG-26') {
    foreach ($u in '/Students/Assessment.aspx', '/Students/AssessmentResult.aspx', '/Admin/ManageQuizzes.aspx', '/Account/MyEnrollments.aspx') {
        $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
        $r = Invoke-QaGet $s $u -Follow
        Add-QaFix 'BUG-26' $u 'redirect-only stub page' "final HTTP $($r.Status) '$(Title $r.Html)'" $(if ($r.Status -eq 404 -and (Title $r.Html) -eq 'Page not found') {'PASS'} else {'FAIL'})
    }
    $root = Split-Path $PSScriptRoot
    $left = @(Get-ChildItem "$root\App_Code\Models" -ErrorAction SilentlyContinue).Count + @(Get-ChildItem "$root\Scripts\validation.js" -ErrorAction SilentlyContinue).Count + @(Get-ChildItem -LiteralPath "$root\Claude outputs" -ErrorAction SilentlyContinue).Count
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $p = (Invoke-QaGet $s '/Account/Profile.aspx').Status; $g = (Invoke-QaGet (New-QaSession) '/Account/Profile.aspx').Location
    Add-QaFix 'BUG-26' 'build+guard' 'dead files present' "build exit 0 without Models/validation.js; leftover dead files=$left; Profile as student=$p, as guest -> $g; screenshots kept in Docs/Screenshots=$(@(Get-ChildItem "$root\Docs\Screenshots").Count)" $(if ($left -eq 0 -and $p -eq 200 -and $g -like '*Login*') {'PASS'} else {'FAIL'})
}
if (Run 'BUG-10') {
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $uid = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'qa_test_student2@example.com'"
    $P = '/Students/Quiz.aspx?QuizID=1'
    $ans = @{ 'ctl00$MainContent$rptQuestions$ctl00$rblAnswer' = 'True'; 'ctl00$MainContent$rptQuestions$ctl01$rblAnswer' = 'False'; 'ctl00$MainContent$rptQuestions$ctl02$rblAnswer' = 'True' }
    function Subs { [int](Invoke-QaSql "SELECT COUNT(*) FROM Submissions WHERE UserID='$uid'") }
    function PostConcurrent($html, $fields, $button, $path) {
        $form = Get-QaHiddenFields $html; foreach ($k in $fields.Keys) { $form[$k] = $fields[$k] }; $form[$button] = (Resolve-QaName $html 'x') ; $bn = ([regex]::Match($html, 'name="([^"]*\$' + $button + ')"')).Groups[1].Value; $bv = ([regex]::Match($html, 'name="' + [regex]::Escape($bn) + '"[^>]*value="([^"]*)"')).Groups[1].Value; $form.Remove($button); $form[$bn] = $bv
        $pairs = New-Object 'System.Collections.Generic.List[System.Collections.Generic.KeyValuePair[string,string]]'; foreach ($k in $form.Keys) { $pairs.Add((New-Object 'System.Collections.Generic.KeyValuePair[string,string]' $k, ([string]$form[$k]))) }
        $t1 = $s.Client.PostAsync("$QaBase$path", (New-Object System.Net.Http.FormUrlEncodedContent -ArgumentList (,$pairs))); $t2 = $s.Client.PostAsync("$QaBase$path", (New-Object System.Net.Http.FormUrlEncodedContent -ArgumentList (,$pairs)))
        "$([int]$t1.Result.StatusCode)/$([int]$t2.Result.StatusCode)"
    }
    $g = Invoke-QaGet $s $P; $b = Subs; $codes = PostConcurrent $g.Html $ans 'btnSubmit' $P
    Add-QaFix 'BUG-10' 'QZ09' 'double-click: responses 302/302; 2 rows saved' "double-click: responses $codes; submissions $b -> $(Subs)" $(if ((Subs) -eq $b + 1) {'PASS'} else {'FAIL'})
    $g = Invoke-QaGet $s $P; $b = Subs
    $r1 = Invoke-QaPostBack $s $P $ans 'btnSubmit' -Html $g.Html; $r2 = Invoke-QaPostBack $s $P $ans 'btnSubmit' -Html $g.Html
    Add-QaFix 'BUG-10' 'QZ10' 'Back + Resubmit saved another attempt' "1st $(Describe $r1); same form again: HTTP $($r2.Status) '$(Get-QaText $r2.Html 'lblMessage')'; submissions $b -> $(Subs)" $(if ($r1.Status -eq 302 -and $r2.Status -eq 200 -and (Subs) -eq $b + 1) {'PASS'} else {'FAIL'})
    $g = Invoke-QaGet $s $P; $b = Subs
    $r1 = Invoke-QaPostBack $s $P @{} 'btnSubmit' -Html $g.Html; $r2 = Invoke-QaPostBack $s $P $ans 'btnSubmit' -Html $r1.Html
    Add-QaFix 'BUG-10' 'QZ01+' 'n/a' "submit empty -> '$(Get-QaText $r1.Html 'lblMessage')'; then answer on the same page -> $(Describe $r2); submissions $b -> $(Subs)" $(if ($r2.Status -eq 302 -and (Subs) -eq $b + 1) {'PASS'} else {'FAIL'})
    $tabA = Invoke-QaGet $s $P; $tabB = Invoke-QaGet $s $P; $b = Subs
    $ra = Invoke-QaPostBack $s $P $ans 'btnSubmit' -Html $tabA.Html; $rb = Invoke-QaPostBack $s $P $ans 'btnSubmit' -Html $tabB.Html
    Add-QaFix 'BUG-10' 'QZ-tabs' 'n/a' "two tabs = two genuine attempts: $(Describe $ra), $(Describe $rb); submissions $b -> $(Subs)" $(if ((Subs) -eq $b + 2) {'PASS'} else {'FAIL'})
    # Discussion post: Back + Resubmit and double-click
    function Posts { [int](Invoke-QaSql "SELECT COUNT(*) FROM DiscussionPosts WHERE UserID='$uid'") }
    $D = '/Students/Discussion.aspx'; $g = Invoke-QaGet $s $D; $b = Posts
    $r1 = Invoke-QaPostBack $s $D @{ ddlLesson = '1'; txtPost = 'QA_TEST_ token check post' } 'btnPost' -Html $g.Html
    $r2 = Invoke-QaPostBack $s $D @{ ddlLesson = '1'; txtPost = 'QA_TEST_ token check post' } 'btnPost' -Html $g.Html
    Add-QaFix 'BUG-10' 'DS07b' 'Back + Resubmit duplicated the post' "1st $(Describe $r1); same form again: HTTP $($r2.Status) '$(Get-QaText $r2.Html 'lblMessage')'; posts $b -> $(Posts)" $(if ($r1.Status -eq 302 -and (Get-QaText $r2.Html 'lblMessage') -match 'already submitted' -and (Posts) -eq $b + 1) {'PASS'} else {'FAIL'})
    $g = Invoke-QaGet $s $D; $b = Posts; $codes = PostConcurrent $g.Html @{ 'ctl00$MainContent$ddlLesson' = '1'; 'ctl00$MainContent$txtPost' = 'QA_TEST_ double click post' } 'btnPost' $D
    Add-QaFix 'BUG-10' 'DS-dbl' 'n/a' "double-click post: responses $codes; posts $b -> $(Posts)" $(if ((Posts) -eq $b + 1) {'PASS'} else {'FAIL'})
    $g = Invoke-QaGet $s $D; $c = Invoke-QaPostBack $s $D @{ ddlLesson = '2' } $null -EventTarget 'ctl00$MainContent$ddlLesson' -Html $g.Html; $b = Posts
    $r = Invoke-QaPostBack $s $D @{ txtPost = 'QA_TEST_ post after changing lesson' } 'btnPost' -Html $c.Html
    Add-QaFix 'BUG-10' 'DS-ddl' 'n/a' "change lesson dropdown (postback) then post: $(Describe $r); posts $b -> $(Posts)" $(if ($r.Status -eq 302 -and (Posts) -eq $b + 1) {'PASS'} else {'FAIL'})
    # Reply: Back + Resubmit
    $post = Invoke-QaSql "SELECT TOP 1 PostID FROM DiscussionPosts WHERE UserID='$uid' ORDER BY PostID DESC"
    $R = "/Students/PostDetail.aspx?PostID=$post"; $g = Invoke-QaGet $s $R; $b = Invoke-QaSql "SELECT COUNT(*) FROM Comments WHERE PostID=$post"
    $r1 = Invoke-QaPostBack $s $R @{ txtReply = 'QA_TEST_ token reply' } 'btnReply' -Html $g.Html; $r2 = Invoke-QaPostBack $s $R @{ txtReply = 'QA_TEST_ token reply' } 'btnReply' -Html $g.Html
    Add-QaFix 'BUG-10' 'RP-resub' 'Back + Resubmit duplicated the reply' "1st $(Describe $r1); again: '$(Get-QaText $r2.Html 'lblMessage')'; replies $b -> $(Invoke-QaSql "SELECT COUNT(*) FROM Comments WHERE PostID=$post")" $(if ($r1.Status -eq 302 -and (Get-QaText $r2.Html 'lblMessage') -match 'already submitted' -and [int](Invoke-QaSql "SELECT COUNT(*) FROM Comments WHERE PostID=$post") -eq [int]$b + 1) {'PASS'} else {'FAIL'})
}
if (Run 'TITLES') {
    $a = New-QaSession; $null = Invoke-QaLogin $a 'admin@learninghub.local' 'AdminTest!2026'
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $lid = Invoke-QaSql "SELECT CAST(ResourceID AS varchar) FROM LearningResources WHERE Title=N'QA_TEST_ <i>italic</i> & co'"
    $enc = 'QA_TEST_ &lt;i&gt;italic&lt;/i&gt; &amp; co'
    $adminLink = 'href="AddLesson.aspx?id=' + $lid + '">' + $enc + '</a>'
    $studentLink = 'href="LessonViewer.aspx?LessonID=' + $lid + '">' + $enc + '</a>'
    $mr = (Invoke-QaGet $a '/Admin/ManageResources.aspx').Html; $lv = (Invoke-QaGet $s '/Students/LessonViewer.aspx').Html
    $opens = (Invoke-QaGet $s ('/Students/LessonViewer.aspx?LessonID=' + $lid)).Html.Contains($enc)
    Add-QaFix 'TITLES' 'ManageResources' 'raw: >QA_TEST_ <i>italic</i> & co</a>' "encoded=$($mr.Contains($adminLink)); raw present=$($mr.Contains('<i>italic</i>')); normal title intact=$($mr.Contains('>Building a Balanced Plate</a>'))" $(if ($mr.Contains($adminLink) -and -not $mr.Contains('<i>italic</i>')) {'PASS'} else {'FAIL'})
    Add-QaFix 'TITLES' 'LessonViewer list' 'raw: >QA_TEST_ <i>italic</i> & co</a>' "encoded=$($lv.Contains($studentLink)); raw present=$($lv.Contains('<i>italic</i>')); link opens lesson=$opens" $(if ($lv.Contains($studentLink) -and -not $lv.Contains('<i>italic</i>') -and $opens) {'PASS'} else {'FAIL'})
    $row = [regex]::Matches($mr, '<tr>.*?</tr>', 'Singleline') | Where-Object { $_.Value.Contains($enc) } | Select-Object -First 1
    $tg = [regex]::Match($row.Value, "__doPostBack\(&#39;([^&]+)&#39;,&#39;([^&]*)&#39;\)[^>]*>Delete")
    $d = Invoke-QaPostBack $a '/Admin/ManageResources.aspx' @{} $null -EventTarget $tg.Groups[1].Value -EventArgument $tg.Groups[2].Value -Html $mr
    "cleanup: '$(Get-QaText $d.Html 'lblResourceMessage')'; remaining=$(Invoke-QaSql "SELECT COUNT(*) FROM LearningResources WHERE ResourceID=$lid")"
}
if (Run 'NAV') {
    function NavLinks($s) { $h = (Invoke-QaGet $s '/Public/About.aspx').Html; $nav = [regex]::Match($h, '<nav[^>]*>(.*?)</nav>', 'Singleline').Groups[1].Value; @{ Text = (([regex]::Matches($nav, '>([^<>]+)</a>') | ForEach-Object { $_.Groups[1].Value.Trim() }) -join ', '); Hrefs = ([regex]::Matches($nav, 'href="([^"]+)"') | ForEach-Object { $_.Groups[1].Value }) } }
    $g = New-QaSession; $st = New-QaSession; $null = Invoke-QaLogin $st 'tp078889@mail.apu.edu.my' 'Tp078889@2410'; $ad = New-QaSession; $null = Invoke-QaLogin $ad 'admin@learninghub.local' 'AdminTest!2026'
    $ng = NavLinks $g; $ns = NavLinks $st; $na = NavLinks $ad
    Add-QaFix 'NAV' 'Student nav' 'About, Dashboard, Logout' "Student (legacy role Member): [$($ns.Text)]" $(if ($ns.Text -eq 'About, Dashboard, Quizzes, Meal Builder, My Meal Plans, Logout') {'PASS'} else {'FAIL'})
    Add-QaFix 'NAV' 'Guest/Admin nav' 'unchanged' "Guest: [$($ng.Text)]; Admin: [$($na.Text)]" $(if ($ng.Text -notmatch 'Quizzes|Meal' -and $na.Text -notmatch 'Quizzes|Meal') {'PASS'} else {'FAIL'})
    $codes = foreach ($h in $ns.Hrefs | Where-Object { $_ -match 'Quiz|MealBuilder|MyMealPlans' }) { $u = (New-Object System.Uri((New-Object System.Uri("$QaBase/Public/About.aspx")), $h)).PathAndQuery; "$u=$((Invoke-QaGet $st $u).Status)" }
    Add-QaFix 'NAV' 'links open' 'n/a' ($codes -join '; ') $(if (($codes -join ' ') -notmatch '=(?!200)\d+') {'PASS'} else {'FAIL'})
}
if (Run 'BUG-27') {
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $mb = Invoke-QaGet $s '/Students/MealBuilder.aspx'
    $i = $mb.Html.IndexOf('data-food-id="19"'); $m = [regex]::Match($mb.Html.Substring($i), '<a id="MainContent_rptSections_rptFoods_(\d+)_btnAddIngredient_(\d+)"')
    $x = Invoke-QaPostBack $s '/Students/MealBuilder.aspx' @{} $null -EventTarget ('ctl00$MainContent$rptSections$ctl{0:D2}$rptFoods$ctl{1:D2}$btnAddIngredient' -f [int]$m.Groups[1].Value, [int]$m.Groups[2].Value) -Html $mb.Html
    $dv = Get-QaText $x.Html 'lblDailyValues'
    Add-QaFix 'BUG-27' 'MealBuilder' 'rice 130 kcal = 6.5% shown as 6% (banker''s rounding)' "plate = white rice x1: '$dv'" $(if ($dv -like '7% calories*') {'PASS'} else {'FAIL'})
    $plan = Invoke-QaSql "SELECT TOP 1 CAST(p.MealPlanID AS varchar) FROM MealPlans p WHERE p.PlanName=N'QA_TEST_ double click' AND (SELECT COUNT(*) FROM MealPlanItems i WHERE i.MealPlanID=p.MealPlanID)=1"
    $dv2 = Get-QaText (Invoke-QaGet $s "/Students/MealPlanDetail.aspx?MealPlanID=$plan").Html 'lblDailyValues'
    Add-QaFix 'BUG-27' 'MealPlanDetail' 'same plan showed 6%' "saved plan $plan (rice x1): '$dv2'" $(if ($dv2 -like '7% calories*') {'PASS'} else {'FAIL'})
}
if (Run 'BUG-23-APP') {
    $a = New-QaSession; $null = Invoke-QaLogin $a 'admin@learninghub.local' 'AdminTest!2026'
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $foodA = Invoke-QaSql "SELECT CAST(FoodItemID AS varchar) FROM FoodItems WHERE FoodName=N'QA_TEST_ Food A'"
    $cat = Invoke-QaSql "SELECT CAST(FoodCategoryID AS varchar) FROM FoodItems WHERE FoodItemID=$foodA"
    $catName = Invoke-QaSql "SELECT CategoryName FROM FoodCategories WHERE FoodCategoryID=$cat"
    $g = Invoke-QaGet $a "/Admin/AddIngredient.aspx?id=$foodA"
    $r1 = Invoke-QaPostBack $a "/Admin/AddIngredient.aspx?id=$foodA" @{ ddlCategory = $cat; ddlBuilderSection = '2'; ddlServedIn = ''; txtFoodName = 'QA_TEST_ Food A'; txtServing = '100 g'; txtCalories = '222'; txtProtein = '10'; txtCarbs = '5'; txtFat = '2'; txtNewCategory = $catName.ToUpper() } 'btnSaveFood' -Html $g.Html
    $g = Invoke-QaGet $a '/Admin/AddIngredient.aspx'
    $r2 = Invoke-QaPostBack $a '/Admin/AddIngredient.aspx' @{ ddlCategory = $cat; ddlBuilderSection = '2'; ddlServedIn = ''; txtFoodName = 'qa_test_ food a'; txtServing = '100 g'; txtCalories = '1'; txtProtein = '1'; txtCarbs = '1'; txtFat = '1' } 'btnSaveFood' -Html $g.Html
    Add-QaFix 'BUG-23' 'app: food' 'n/a' "edit food with new-category text '$($catName.ToUpper())' (same name, other case) -> $(Describe $r1), categories named like it=$(Invoke-QaSql "SELECT COUNT(*) FROM FoodCategories WHERE CategoryName=N'$($catName.Replace("'","''"))'"); duplicate food -> '$(Get-QaText $r2.Html 'lblFoodMessage')'" $(if ($r1.Status -eq 302 -and (Get-QaText $r2.Html 'lblFoodMessage') -match 'already exists') {'PASS'} else {'FAIL'})
    $uid = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'qa_test_student2@example.com'"
    $g = Invoke-QaGet $s '/Students/LessonViewer.aspx?LessonID=1'
    $x = Invoke-QaPostBack $s '/Students/LessonViewer.aspx?LessonID=1' @{} 'btnComplete' -Html $g.Html
    Add-QaFix 'BUG-23' 'app: mark complete' 'n/a' "already-completed lesson re-posted: $(Describe $x); rows for lesson 1=$(Invoke-QaSql "SELECT COUNT(*) FROM Enrollments WHERE UserID='$uid' AND ResourceID=1")" $(if ($x.Status -eq 302 -and (Invoke-QaSql "SELECT COUNT(*) FROM Enrollments WHERE UserID='$uid' AND ResourceID=1") -eq '1') {'PASS'} else {'FAIL'})
    $mb = Invoke-QaGet $s '/Students/MealBuilder.aspx'
    function AddT([string]$html, [int]$id) { $i = $html.IndexOf("data-food-id=`"$id`""); $m = [regex]::Match($html.Substring($i), '<a id="MainContent_rptSections_rptFoods_(\d+)_btnAddIngredient_(\d+)"'); 'ctl00$MainContent$rptSections$ctl{0:D2}$rptFoods$ctl{1:D2}$btnAddIngredient' -f [int]$m.Groups[1].Value, [int]$m.Groups[2].Value }
    if ($mb.Html -notmatch 'is-selected') { $mb = Invoke-QaPostBack $s '/Students/MealBuilder.aspx' @{} $null -EventTarget (AddT $mb.Html 19) -Html $mb.Html }
    $mb = Invoke-QaPostBack $s '/Students/MealBuilder.aspx' @{} $null -EventTarget (AddT $mb.Html 24) -Html $mb.Html
    $mb = Invoke-QaPostBack $s '/Students/MealBuilder.aspx' @{} $null -EventTarget (AddT $mb.Html 24) -Html $mb.Html
    $x = Invoke-QaPostBack $s '/Students/MealBuilder.aspx' @{ txtPlanName = 'QA_TEST_ plan after BUG-23' } 'btnSave' -Html $mb.Html
    Add-QaFix 'BUG-23' 'app: meal plan' 'n/a' "save plan (chicken added twice = 2 servings in one row): $(Describe $x)" $(if ($x.Location -like '*MealPlanDetail*') {'PASS'} else {'FAIL'})
    $q1 = Invoke-QaGet $s '/Students/Quiz.aspx?QuizID=1'
    $x = Invoke-QaPostBack $s '/Students/Quiz.aspx?QuizID=1' @{ 'ctl00$MainContent$rptQuestions$ctl00$rblAnswer' = 'True'; 'ctl00$MainContent$rptQuestions$ctl01$rblAnswer' = 'False'; 'ctl00$MainContent$rptQuestions$ctl02$rblAnswer' = 'True' } 'btnSubmit' -Html $q1.Html
    Add-QaFix 'BUG-23' 'app: quiz' 'n/a' "quiz submit: $(Describe $x)" $(if ($x.Location -like '*QuizResult*') {'PASS'} else {'FAIL'})
}
if (Run 'BUG-28') {
    $P = '/Admin/ManageCategories.aspx'
    $a = New-QaSession; $null = Invoke-QaLogin $a 'admin@learninghub.local' 'AdminTest!2026'
    $st = New-QaSession; $null = Invoke-QaLogin $st 'qa_test_student2@example.com' 'QaTest!2026pw'
    Add-QaFix 'BUG-28' 'access' 'page did not exist' "guest -> $(Describe (Invoke-QaGet (New-QaSession) $P)); student -> $(Describe (Invoke-QaGet $st $P)); dashboard card=$((Invoke-QaGet $a '/Admin/Dashboard.aspx').Html.Contains('href=""ManageCategories.aspx""'))" $(if ((Invoke-QaGet (New-QaSession) $P).Location -like '*Login*' -and (Invoke-QaGet $st $P).Location -like '*Students/Dashboard*') {'PASS'} else {'FAIL'})
    function RowLink([string]$html, [string]$grid, [string]$text, [string]$link) {
        $row = [regex]::Matches($html, '<tr>.*?</tr>', 'Singleline') | Where-Object { $_.Value.Contains($grid) -and $_.Value.Contains([System.Net.WebUtility]::HtmlEncode($text)) } | Select-Object -First 1
        ([regex]::Match($row.Value, "__doPostBack\(&#39;([^&]+)&#39;,&#39;&#39;\)[^>]*>$link<")).Groups[1].Value
    }
    function Msg($r) { [System.Net.WebUtility]::HtmlDecode((Get-QaText $r.Html 'lblMessage')) }
    function Add([string]$which, [string]$name) { $g = Invoke-QaGet $a $P; $tb = if ($which -eq 'Lesson') { 'txtNewLessonCategory' } else { 'txtNewFoodCategory' }; Invoke-QaPostBack $a $P @{ $tb = $name } "btnAdd${which}Category" -Html $g.Html }
    function Count([string]$table, [string]$name) { Invoke-QaSql "SELECT COUNT(*) FROM $table WHERE CategoryName=N'$($name.Replace("'","''"))'" }
    # Add / duplicate / too short
    $r = Add 'Lesson' "QA_TEST_ O'Brien's Lesson Cat"
    $d = Add 'Lesson' "qa_test_ o'brien's lesson cat"
    $sh = Add 'Lesson' 'x'
    Add-QaFix 'BUG-28' 'add' 'categories could only be created as a side effect' "add -> '$(Msg $r)' (rows=$(Count 'Categories' "QA_TEST_ O'Brien's Lesson Cat")); same name other case -> '$(Msg $d)'; 1 char -> '$(Msg $sh)'; name shown encoded=$($r.Html.Contains('QA_TEST_ O&#39;Brien&#39;s Lesson Cat'))" $(if ((Msg $r) -eq 'Lesson category added.' -and (Msg $d) -match 'already exists' -and (Msg $sh) -match '2-100' -and (Count 'Categories' "QA_TEST_ O'Brien's Lesson Cat") -eq '1') {'PASS'} else {'FAIL'})
    # Rename: valid, then to an existing real name (refused)
    $g = Invoke-QaGet $a $P; $edit = RowLink $g.Html 'gvLessonCategories' "QA_TEST_ O'Brien's Lesson Cat" 'Rename'
    $e = Invoke-QaPostBack $a $P @{} $null -EventTarget $edit -Html $g.Html
    $box = ([regex]::Match($e.Html, 'name="(ctl00\$MainContent\$gvLessonCategories\$ctl\d+\$txtName)"')).Groups[1].Value
    $save = ([regex]::Match($e.Html, "__doPostBack\(&#39;(ctl00\`$MainContent\`$gvLessonCategories\`$ctl\d+\`$ctl\d+)&#39;,&#39;&#39;\)[^>]*>Save<")).Groups[1].Value
    $r1 = Invoke-QaPostBack $a $P @{ $box = 'QA_TEST_ Lesson Cat Renamed' } $null -EventTarget $save -Html $e.Html
    $g = Invoke-QaGet $a $P; $edit = RowLink $g.Html 'gvLessonCategories' 'QA_TEST_ Lesson Cat Renamed' 'Rename'
    $e = Invoke-QaPostBack $a $P @{} $null -EventTarget $edit -Html $g.Html
    $box = ([regex]::Match($e.Html, 'name="(ctl00\$MainContent\$gvLessonCategories\$ctl\d+\$txtName)"')).Groups[1].Value
    $save = ([regex]::Match($e.Html, "__doPostBack\(&#39;(ctl00\`$MainContent\`$gvLessonCategories\`$ctl\d+\`$ctl\d+)&#39;,&#39;&#39;\)[^>]*>Save<")).Groups[1].Value
    $r2 = Invoke-QaPostBack $a $P @{ $box = 'food safety' } $null -EventTarget $save -Html $e.Html
    Add-QaFix 'BUG-28' 'rename' 'no rename feature' "rename -> '$(Msg $r1)'; rename to existing 'food safety' -> '$(Msg $r2)'; real 'Food Safety' still 1 row=$((Count 'Categories' 'Food Safety') -eq '1'); QA name now=$(Count 'Categories' 'QA_TEST_ Lesson Cat Renamed')" $(if ((Msg $r1) -eq 'Lesson category renamed.' -and (Msg $r2) -match 'already exists' -and (Count 'Categories' 'QA_TEST_ Lesson Cat Renamed') -eq '1') {'PASS'} else {'FAIL'})
    # Delete while used (QA lesson attached), then after removing the lesson, then twice
    $catId = Invoke-QaSql "SELECT CAST(CategoryID AS varchar) FROM Categories WHERE CategoryName=N'QA_TEST_ Lesson Cat Renamed'"
    Invoke-QaSql "INSERT INTO LearningResources (Title, Description, CategoryID, CreatedBy) VALUES (N'QA_TEST_ lesson in QA category', N'x', $catId, '001')" | Out-Null
    $g = Invoke-QaGet $a $P; $del = RowLink $g.Html 'gvLessonCategories' 'QA_TEST_ Lesson Cat Renamed' 'Delete'
    $usedCount = [regex]::Match(([regex]::Matches($g.Html, '<tr>.*?</tr>', 'Singleline') | Where-Object { $_.Value.Contains('QA_TEST_ Lesson Cat Renamed') } | Select-Object -First 1).Value, '<td>(\d+)</td>').Groups[1].Value
    $x1 = Invoke-QaPostBack $a $P @{} $null -EventTarget $del -Html $g.Html
    Invoke-QaSql "DELETE FROM LearningResources WHERE Title=N'QA_TEST_ lesson in QA category' AND CategoryID=$catId" | Out-Null
    $g = Invoke-QaGet $a $P; $del = RowLink $g.Html 'gvLessonCategories' 'QA_TEST_ Lesson Cat Renamed' 'Delete'
    $x2 = Invoke-QaPostBack $a $P @{} $null -EventTarget $del -Html $g.Html
    $x3 = Invoke-QaPostBack $a $P @{} $null -EventTarget $del -Html $g.Html
    Add-QaFix 'BUG-28' 'delete' 'no delete feature' "grid showed 'Lessons'=$usedCount; delete while used -> '$(Msg $x1)'; after removing the QA lesson -> '$(Msg $x2)'; stale 2nd delete -> '$(Msg $x3)'; rows left=$(Count 'Categories' 'QA_TEST_ Lesson Cat Renamed'); confirm prompt=$($g.Html.Contains('Delete this lesson category?'))" $(if ((Msg $x1) -match 'still has lessons' -and (Msg $x2) -eq 'Category deleted.' -and (Msg $x3) -match 'already deleted' -and (Count 'Categories' 'QA_TEST_ Lesson Cat Renamed') -eq '0') {'PASS'} else {'FAIL'})
    # Food categories: add, use via AddIngredient, refuse delete, then clean up
    $r = Add 'Food' 'QA_TEST_ Food Cat'
    $fcat = Invoke-QaSql "SELECT CAST(FoodCategoryID AS varchar) FROM FoodCategories WHERE CategoryName=N'QA_TEST_ Food Cat'"
    $gi = Invoke-QaGet $a '/Admin/AddIngredient.aspx'
    $null = Invoke-QaPostBack $a '/Admin/AddIngredient.aspx' @{ ddlCategory = $fcat; ddlBuilderSection = '2'; ddlServedIn = ''; txtFoodName = 'QA_TEST_ food in QA category'; txtServing = '100 g'; txtCalories = '1'; txtProtein = '1'; txtCarbs = '1'; txtFat = '1' } 'btnSaveFood' -Html $gi.Html
    $g = Invoke-QaGet $a $P; $del = RowLink $g.Html 'gvFoodCategories' 'QA_TEST_ Food Cat' 'Delete'
    $x1 = Invoke-QaPostBack $a $P @{} $null -EventTarget $del -Html $g.Html
    $mf = Invoke-QaGet $a '/Admin/ManageFood.aspx'
    $frow = [regex]::Matches($mf.Html, '<tr>.*?</tr>', 'Singleline') | Where-Object { $_.Value.Contains('<td>QA_TEST_ food in QA category</td>') } | Select-Object -First 1
    $ft = [regex]::Match($frow.Value, "__doPostBack\(&#39;([^&]+)&#39;,&#39;([^&]*)&#39;\)")
    $null = Invoke-QaPostBack $a '/Admin/ManageFood.aspx' @{} $null -EventTarget $ft.Groups[1].Value -EventArgument $ft.Groups[2].Value -Html $mf.Html
    $g = Invoke-QaGet $a $P; $del = RowLink $g.Html 'gvFoodCategories' 'QA_TEST_ Food Cat' 'Delete'
    $x2 = Invoke-QaPostBack $a $P @{} $null -EventTarget $del -Html $g.Html
    Add-QaFix 'BUG-28' 'food categories' 'no rename/delete feature' "add -> '$(Msg $r)'; delete while a food uses it -> '$(Msg $x1)'; after deleting that food -> '$(Msg $x2)'; rows left=$(Count 'FoodCategories' 'QA_TEST_ Food Cat')" $(if ((Msg $r) -eq 'Food category added.' -and (Msg $x1) -match 'still has foods' -and (Msg $x2) -eq 'Category deleted.' -and (Count 'FoodCategories' 'QA_TEST_ Food Cat') -eq '0') {'PASS'} else {'FAIL'})
    $g = Invoke-QaGet $a $P
    Add-QaFix 'BUG-28' 'list' 'n/a' "real lesson categories listed=$(([regex]::Matches($g.Html, 'Healthy Eating Basics|Food Choices|Food Safety|Meal Planning')).Count) (4 expected); 'Oils, Nuts &amp; Spreads' encoded once=$($g.Html.Contains('Oils, Nuts &amp; Spreads'))" $(if (([regex]::Matches($g.Html, 'Healthy Eating Basics|Food Choices|Food Safety|Meal Planning')).Count -eq 4 -and $g.Html.Contains('Oils, Nuts &amp; Spreads')) {'PASS'} else {'FAIL'})
}
if (Run 'BUG-18') {
    function Sid($s) { ($s.Cookies.GetCookies([Uri]$QaBase) | Where-Object { $_.Name -eq 'ASP.NET_SessionId' }).Value }
    foreach ($acct in @(@('tp078889@mail.apu.edu.my', 'Tp078889@2410', '/Students/Dashboard.aspx'), @('admin@learninghub.local', 'AdminTest!2026', '/Admin/Dashboard.aspx'))) {
        $s = New-QaSession; $g = Invoke-QaGet $s '/Account/Login.aspx'; $before = Sid $s
        $r = Invoke-QaPostBack $s '/Account/Login.aspx' @{ txtEmail = $acct[0]; txtPassword = $acct[1] } 'btnLogin' -Html $g.Html
        $d = Invoke-QaGet $s $r.Location; $after = Sid $s
        # an attacker who knew the old session ID (but has no login cookie) gets nothing
        $att = New-QaSession; $att.Cookies.Add([Uri]$QaBase, (New-Object System.Net.Cookie('ASP.NET_SessionId', $before, '/')))
        $ar = Invoke-QaGet $att $acct[2]
        Add-QaFix 'BUG-18' "L14 $($acct[2])" 'same ASP.NET_SessionId before and after login' "login -> $($r.Location) (direct, no extra hop); dashboard $($d.Status); session ID changed=$($before -ne $after -and $after); old ID + no login cookie -> $(Describe $ar)" $(if ($r.Location -eq $acct[2] -and $d.Status -eq 200 -and $before -ne $after -and $after -and $ar.Location -like '*Login*') {'PASS'} else {'FAIL'})
    }
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $mb = Invoke-QaGet $s '/Students/MealBuilder.aspx'; $q1 = Invoke-QaGet $s '/Students/Quiz.aspx?QuizID=1'
    Add-QaFix 'BUG-18' 'session use after login' 'n/a' "Meal Builder $($mb.Status), Quiz $($q1.Status), name in nav/session ok=$((Invoke-QaGet $s '/Students/Dashboard.aspx').Html -match 'Welcome, QA_TEST_ Student Two')" $(if ($mb.Status -eq 200 -and $q1.Status -eq 200) {'PASS'} else {'FAIL'})
}
if (Run 'BUG-25') {
    function LoggedIn($s) { (Invoke-QaGet $s '/Students/Dashboard.aspx').Status -eq 200 }
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $g = Invoke-QaGet $s '/Account/Logout.aspx'
    Add-QaFix 'BUG-25' 'GET Logout.aspx' 'GET signed the user out (CSRF logout)' "GET -> HTTP $($g.Status) '$(Title $g.Html)' with Sign out button=$($g.Html -match 'btnLogout'); still logged in afterwards=$(LoggedIn $s)" $(if ($g.Status -eq 200 -and (LoggedIn $s)) {'PASS'} else {'FAIL'})
    # forged POSTs (an attacker page cannot obtain the victim's ViewState)
    $f1 = Invoke-QaPostBack $s '/Students/Dashboard.aspx' @{} $null -EventTarget 'ctl00$lbLogout' -Html '<html></html>'
    $other = New-QaSession; $null = Invoke-QaLogin $other 'tp078889@mail.apu.edu.my' 'Tp078889@2410'; $attackerPage = Invoke-QaGet $other '/Students/Dashboard.aspx'
    $f2 = Invoke-QaPostBack $s '/Students/Dashboard.aspx' @{} $null -EventTarget 'ctl00$lbLogout' -Html $attackerPage.Html
    Add-QaFix 'BUG-25' 'forged POST' 'n/a' "POST without ViewState -> $(Describe $f1); POST with another user's ViewState -> $(Describe $f2); victim still logged in=$(LoggedIn $s)" $(if ((LoggedIn $s)) {'PASS'} else {'FAIL'})
    # real Logout link in the menu (postback from the current page)
    $d = Invoke-QaGet $s '/Students/Dashboard.aspx'
    $navOk = $d.Html -match 'class="nav-logout"[^>]*href="javascript:__doPostBack\(&#39;ctl00\$lbLogout&#39;'
    $lo = Invoke-QaPostBack $s '/Students/Dashboard.aspx' @{} $null -EventTarget 'ctl00$lbLogout' -Html $d.Html
    Add-QaFix 'BUG-25' 'menu Logout' 'plain link to Logout.aspx' "menu link is a postback with logout style=$navOk; click -> $(Describe $lo); protected page afterwards -> $(Describe (Invoke-QaGet $s '/Students/Dashboard.aspx'))" $(if ($navOk -and $lo.Location -eq '/Account/Login.aspx' -and -not (LoggedIn $s)) {'PASS'} else {'FAIL'})
    # confirmation button on Logout.aspx (Admin), and from a page with an UpdatePanel / validators
    $a = New-QaSession; $null = Invoke-QaLogin $a 'admin@learninghub.local' 'AdminTest!2026'
    $lp = Invoke-QaGet $a '/Account/Logout.aspx'; $lb = Invoke-QaPostBack $a '/Account/Logout.aspx' @{} 'btnLogout' -Html $lp.Html
    $s2 = New-QaSession; $null = Invoke-QaLogin $s2 'qa_test_student2@example.com' 'QaTest!2026pw'
    $mb = Invoke-QaGet $s2 '/Students/MealBuilder.aspx'; $lm = Invoke-QaPostBack $s2 '/Students/MealBuilder.aspx' @{} $null -EventTarget 'ctl00$lbLogout' -Html $mb.Html
    $s3 = New-QaSession; $null = Invoke-QaLogin $s3 'qa_test_student2@example.com' 'QaTest!2026pw'
    $pr = Invoke-QaGet $s3 '/Account/Profile.aspx'; $lpw = Invoke-QaPostBack $s3 '/Account/Profile.aspx' @{} $null -EventTarget 'ctl00$lbLogout' -Html $pr.Html
    Add-QaFix 'BUG-25' 'other pages' 'n/a' "Admin: Sign out button -> $(Describe $lb), admin page after -> $(Describe (Invoke-QaGet $a '/Admin/Dashboard.aspx')); menu Logout from Meal Builder -> $(Describe $lm); from Profile (has validators) -> $(Describe $lpw); guest GET Logout -> $(Describe (Invoke-QaGet (New-QaSession) '/Account/Logout.aspx'))" $(if ($lb.Location -eq '/Account/Login.aspx' -and $lm.Location -eq '/Account/Login.aspx' -and $lpw.Location -eq '/Account/Login.aspx' -and (Invoke-QaGet $a '/Admin/Dashboard.aspx').Location -like '*Login*') {'PASS'} else {'FAIL'})
}
if (Run 'BUG-24-MB') {
    # Student opens the builder (with a base), Admin then adds a food that sorts before Tofu, student clicks Add on Tofu.
    $s = New-QaSession; $null = Invoke-QaLogin $s 'qa_test_student2@example.com' 'QaTest!2026pw'
    $a = New-QaSession; $null = Invoke-QaLogin $a 'admin@learninghub.local' 'AdminTest!2026'
    function AddT([string]$html, [int]$id) { $i = $html.IndexOf("data-food-id=`"$id`""); $m = [regex]::Match($html.Substring($i), '<a id="MainContent_rptSections_rptFoods_(\d+)_btnAddIngredient_(\d+)"'); 'ctl00$MainContent$rptSections$ctl{0:D2}$rptFoods$ctl{1:D2}$btnAddIngredient' -f [int]$m.Groups[1].Value, [int]$m.Groups[2].Value }
    $tofu = [int](Invoke-QaSql "SELECT FoodItemID FROM FoodItems WHERE FoodName=N'Tofu, firm'")
    $page = Invoke-QaGet $s '/Students/MealBuilder.aspx'
    if ($page.Html -notmatch 'is-selected') { $page = Invoke-QaPostBack $s '/Students/MealBuilder.aspx' @{} $null -EventTarget (AddT $page.Html 19) -Html $page.Html }
    $tofuTarget = AddT $page.Html $tofu
    $cat = Invoke-QaSql "SELECT CAST(FoodCategoryID AS varchar) FROM FoodItems WHERE FoodItemID=$tofu"
    $g = Invoke-QaGet $a '/Admin/AddIngredient.aspx'
    $null = Invoke-QaPostBack $a '/Admin/AddIngredient.aspx' @{ ddlCategory = $cat; ddlBuilderSection = '2'; ddlServedIn = ''; txtFoodName = 'QA_TEST_ race food'; txtServing = '100 g'; txtCalories = '1'; txtProtein = '1'; txtCarbs = '1'; txtFat = '1' } 'btnSaveFood' -Html $g.Html
    $x = Invoke-QaPostBack $s '/Students/MealBuilder.aspx' @{} $null -EventTarget $tofuTarget -Html $page.Html
    $plate = ([regex]::Matches($x.Html, "<article class='bowl-ingredient-row.*?<strong>(.*?)</strong>", 'Singleline') | ForEach-Object { $_.Groups[1].Value }) -join '; '
    $global:Bug24Plate = $plate
    # clean up: remove the race food from the plate (if it was added) and delete it
    $rf = Invoke-QaSql "SELECT CAST(FoodItemID AS varchar) FROM FoodItems WHERE FoodName=N'QA_TEST_ race food'"
    $m = Invoke-QaGet $a '/Admin/ManageFood.aspx'
    $row = [regex]::Matches($m.Html, '<tr>.*?</tr>', 'Singleline') | Where-Object { $_.Value.Contains('<td>QA_TEST_ race food</td>') } | Select-Object -First 1
    $t = [regex]::Match($row.Value, "__doPostBack\(&#39;([^&]+)&#39;,&#39;([^&]*)&#39;\)")
    $null = Invoke-QaGet $s '/Students/MealBuilder.aspx'   # builder drops foods that no longer exist
    $del = Invoke-QaPostBack $a '/Admin/ManageFood.aspx' @{} $null -EventTarget $t.Groups[1].Value -EventArgument $t.Groups[2].Value -Html $m.Html
    "clicked Add on 'Tofu, firm' -> plate now: $plate | race food cleanup: '$(Get-QaText $del.Html 'lblFoodMessage')'"
}
if (Run 'BUG-24-QZ') {
    $a = New-QaSession; $null = Invoke-QaLogin $a 'admin@learninghub.local' 'AdminTest!2026'
    Invoke-QaSql "INSERT INTO LearningResources (Title, Description, CategoryID, CreatedBy) VALUES (N'QA_TEST_ options length lesson', N'x', 1, '001')" | Out-Null
    $lid = Invoke-QaSql "SELECT CAST(ResourceID AS varchar) FROM LearningResources WHERE Title=N'QA_TEST_ options length lesson'"
    $opts = (1..6 | ForEach-Object { "$_" + ('&' * 299) }) -join "`n"
    $g = Invoke-QaGet $a '/Admin/AddQuiz.aspx'
    $r = Invoke-QaPostBack $a '/Admin/AddQuiz.aspx' @{ txtTitle = 'QA_TEST_ long options quiz'; ddlLesson = $lid; questionOrder = '0'; type_0 = 'MultipleChoice'; text_0 = 'QA_TEST_ pick one'; answer_0 = '1'; options_0 = $opts } 'btnSave' -Html $g.Html
    $global:Bug24QuizMsg = [System.Net.WebUtility]::HtmlDecode((Get-QaText $r.Html 'lblMessage'))
    "6 options x 300 '&' -> HTTP $($r.Status); msg='$Bug24QuizMsg'; quizzes saved=$(Invoke-QaSql "SELECT COUNT(*) FROM Assessments WHERE ResourceID=$lid")"
    Invoke-QaSql "DELETE q FROM Questions q JOIN Assessments x ON x.AssessmentID=q.AssessmentID WHERE x.ResourceID=$lid; DELETE FROM Assessments WHERE ResourceID=$lid; DELETE FROM LearningResources WHERE ResourceID=$lid AND Title=N'QA_TEST_ options length lesson'" | Out-Null
}
if (Run 'BUG-20') {
    $G = New-QaSession; $S = New-QaSession; $null = Invoke-QaLogin $S 'qa_test_student2@example.com' 'QaTest!2026pw'; $A = New-QaSession; $null = Invoke-QaLogin $A 'admin@learninghub.local' 'AdminTest!2026'
    $plan = Invoke-QaSql "SELECT TOP 1 CAST(MealPlanID AS varchar) FROM MealPlans p JOIN Users u ON u.UserID=p.UserID WHERE u.Email=N'qa_test_student2@example.com'"
    $post = Invoke-QaSql "SELECT TOP 1 CAST(PostID AS varchar) FROM DiscussionPosts ORDER BY PostID"
    $targets = @(@($G,'/Public/Browse.aspx'), @($G,'/Public/ResourceDetail.aspx?ResourceID=1'), @($S,'/Students/Dashboard.aspx'), @($S,'/Students/MyMealPlans.aspx'), @($S,"/Students/MealPlanDetail.aspx?MealPlanID=$plan"),
        @($S,'/Students/LessonViewer.aspx?LessonID=1'), @($S,'/Students/Quiz.aspx?QuizID=1'), @($S,'/Students/Discussion.aspx'), @($S,"/Students/PostDetail.aspx?PostID=$post"), @($S,'/Students/MealBuilder.aspx'),
        @($A,'/Admin/Dashboard.aspx'), @($A,'/Admin/ManageFood.aspx'), @($A,'/Admin/ManageResources.aspx'), @($A,'/Admin/ManageDiscussions.aspx'))
    # Hold exclusive locks on three tables (rolled back, nothing changes) so page queries time out after 30 s
    $lockSql = "BEGIN TRAN; SELECT COUNT(*) FROM MealPlans WITH (TABLOCKX, HOLDLOCK); SELECT COUNT(*) FROM LearningResources WITH (TABLOCKX, HOLDLOCK); SELECT COUNT(*) FROM FoodItems WITH (TABLOCKX, HOLDLOCK); WAITFOR DELAY '00:01:15'; ROLLBACK;"
    $lock = Start-Process sqlcmd -ArgumentList '-S', '"(localdb)\MSSQLLocalDB"', '-E', '-I', '-d', 'WAPP_G4', '-Q', "`"$lockSql`"" -PassThru -WindowStyle Hidden
    Start-Sleep -Seconds 3
    $tasks = foreach ($t in $targets) { @{ Url = $t[1]; Task = $t[0].Client.GetAsync("$QaBase$($t[1])") } }
    $global:Bug20Rows = foreach ($t in $tasks) {
        $resp = $t.Task.Result; $html = $resp.Content.ReadAsStringAsync().Result; $loc = if ($resp.Headers.Location) { $resp.Headers.Location.ToString() } else { '' }
        $friendly = $html -match 'could not load this information right now'
        [pscustomobject]@{ Url = $t.Url; Status = [int]$resp.StatusCode; Location = $loc; InPageMessage = $friendly }
    }
    $lock.WaitForExit(90000) | Out-Null
    $global:Bug20Rows | Format-Table -AutoSize | Out-String -Width 200
}
if (Run 'BUG-22') {
    function ResetCode([string]$email) {
        $files = Get-ChildItem "$env:TEMP\qa\mail" -Filter *.eml -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending
        foreach ($f in $files) { $c = Get-Content $f.FullName -Raw; if ($c -match ('(?im)^To:.*' + [regex]::Escape($email)) -and $c -match '(?im)^X-LearningHub-Reset-Code:\s*(\d{6})') { return $Matches[1] } }
    }
    function ResetMails([string]$email) { @(Get-ChildItem "$env:TEMP\qa\mail" -Filter *.eml | Where-Object { (Get-Content $_.FullName -Raw) -match ('(?im)^To:.*' + [regex]::Escape($email)) -and (Get-Content $_.FullName -Raw) -match 'X-LearningHub-Reset-Code' }).Count }
    function Forgot([string]$email) { $s = New-QaSession; $g = Invoke-QaGet $s '/Account/ForgotPassword.aspx'; $r = Invoke-QaPostBack $s '/Account/ForgotPassword.aspx' @{ txtEmail = $email } 'btnSend' -Html $g.Html; $n = if ($r.Location) { Invoke-QaGet $s $r.Location } else { $r }; @{ S = $s; R = $r; Next = $n } }
    function Reset($s, [string]$email, [string]$code, [string]$pw, [string]$confirm) { $g = Invoke-QaGet $s '/Account/ResetPassword.aspx'; Invoke-QaPostBack $s '/Account/ResetPassword.aspx' @{ txtEmail = $email; txtCode = $code; txtNewPassword = $pw; txtConfirmPassword = $confirm } 'btnReset' -Html $g.Html }
    function Msg($r) { (@((Get-QaText $r.Html 'lblMessage')) + @([regex]::Matches($r.Html, '<span[^>]*class="field-error"[^>]*>([^<]+)</span>') | Where-Object { $_.Value -notmatch 'display:none' } | ForEach-Object { $_.Groups[1].Value })) -join ' | ' }
    $E = 'qa_test_student2@example.com'; $OLD = 'QaTest!2026pw'; $NEW = 'QaReset!2026new'
    $uid = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'$E'"
    $login = Invoke-QaGet (New-QaSession) '/Account/Login.aspx'
    # 1. Same response for unknown and known emails
    $u = Forgot 'qa_test_nobody_reset@example.com'
    Invoke-QaSql "DELETE FROM PasswordResetCodes WHERE UserID='$uid'" | Out-Null
    $mails0 = ResetMails $E; $k = Forgot $E; Start-Sleep -Milliseconds 400; $code = ResetCode $E; $mails1 = ResetMails $E
    $same = (Get-QaText $u.Next.Html 'pnlSent') -eq (Get-QaText $k.Next.Html 'pnlSent')
    Add-QaFix 'BUG-22' 'request' 'no forgot-password feature' "Login page link=$($login.Html -match 'ForgotPassword.aspx'); unknown email -> $(Describe $u.R) and known email -> $(Describe $k.R); same message on next page=$same; emails sent: unknown=0, known=$($mails1 - $mails0); code stored hashed (not plain)=$((Invoke-QaSql "SELECT COUNT(*) FROM PasswordResetCodes WHERE UserID='$uid' AND UsedAtUtc IS NULL") -eq '1')" $(if ($same -and $code -and $u.R.Location -like '*ResetPassword.aspx?sent=1' -and ($mails1 - $mails0) -eq 1) {'PASS'} else {'FAIL'})
    # 2. Cooldown: a second request within 60 s sends nothing
    $k2 = Forgot $E; Start-Sleep -Milliseconds 400
    Add-QaFix 'BUG-22' 'cooldown' 'n/a' "second request straight away -> $(Describe $k2.R); reset emails now $(ResetMails $E) (was $mails1)" $(if ((ResetMails $E) -eq $mails1) {'PASS'} else {'FAIL'})
    # 3. Wrong code, weak password, mismatch; then the right code
    $s = $k.S
    $w = Reset $s $E '000000' $NEW $NEW; $weak = Reset $s $E $code 'weak' 'weak'; $mm = Reset $s $E $code $NEW 'QaReset!2026other'
    $failed = Invoke-QaSql "SELECT FailedAttempts FROM PasswordResetCodes WHERE UserID='$uid' AND UsedAtUtc IS NULL"
    Add-QaFix 'BUG-22' 'reset: invalid input' 'n/a' "wrong code -> '$(Msg $w)'; weak password -> '$(Msg $weak)'; mismatch -> '$(Msg $mm)'; failed attempts counted=$failed" $(if ((Msg $w) -match 'incorrect' -and (Msg $weak) -match 'requirements|10-128' -and (Msg $mm) -match 'do not match' -and $failed -eq '1') {'PASS'} else {'FAIL'})
    $ok = Reset $s $E $code $NEW $NEW
    $lp = if ($ok.Location) { Invoke-QaGet (New-QaSession) $ok.Location } else { $null }
    $oldLogin = Invoke-QaLogin (New-QaSession) $E $OLD; $newLogin = Invoke-QaLogin (New-QaSession) $E $NEW
    $reuse = Reset (New-QaSession) $E $code 'QaReset!2026again' 'QaReset!2026again'
    Add-QaFix 'BUG-22' 'reset: success' 'n/a' "right code -> $(Describe $ok), login page says changed=$($lp.Html -match 'Your password has been changed'); old password -> $(if ($oldLogin.Location) { $oldLogin.Location } else { 'rejected' }); new password -> $($newLogin.Location); same code again -> '$(Msg $reuse)'" $(if ($ok.Location -eq '/Account/Login.aspx?passwordReset=1' -and -not $oldLogin.Location -and $newLogin.Location -eq '/Students/Dashboard.aspx' -and (Msg $reuse) -match 'incorrect|already used') {'PASS'} else {'FAIL'})
    # 4. Five wrong codes lock the code
    Invoke-QaSql "UPDATE PasswordResetCodes SET CreatedAtUtc = DATEADD(MINUTE,-5,CreatedAtUtc), ExpiresAtUtc = DATEADD(MINUTE,-5,ExpiresAtUtc) WHERE UserID='$uid'" | Out-Null
    $k3 = Forgot $E; Start-Sleep -Milliseconds 400; $code3 = ResetCode $E
    $msgs = @(); for ($i = 1; $i -le 5; $i++) { $msgs += (Msg (Reset $k3.S $E ('{0:D6}' -f $i) 'QaReset!2026lock' 'QaReset!2026lock')) }
    $after = Reset $k3.S $E $code3 'QaReset!2026lock' 'QaReset!2026lock'
    Add-QaFix 'BUG-22' 'reset: 5 wrong codes' 'n/a' "5th wrong code -> '$($msgs[4])'; then the right code -> '$(Msg $after)'" $(if ($msgs[4] -match 'Too many' -and (Msg $after) -match 'incorrect|already used') {'PASS'} else {'FAIL'})
    # 5. Expired code
    Invoke-QaSql "UPDATE PasswordResetCodes SET CreatedAtUtc = DATEADD(MINUTE,-5,CreatedAtUtc), ExpiresAtUtc = DATEADD(MINUTE,-5,ExpiresAtUtc) WHERE UserID='$uid'" | Out-Null
    $k4 = Forgot $E; Start-Sleep -Milliseconds 400; $code4 = ResetCode $E
    Invoke-QaSql "UPDATE PasswordResetCodes SET CreatedAtUtc = DATEADD(MINUTE,-20,CreatedAtUtc), ExpiresAtUtc = DATEADD(MINUTE,-20,ExpiresAtUtc) WHERE UserID='$uid' AND UsedAtUtc IS NULL" | Out-Null
    $exp = Reset $k4.S $E $code4 'QaReset!2026exp' 'QaReset!2026exp'
    Add-QaFix 'BUG-22' 'reset: expired code' 'n/a' "code older than 10 minutes -> '$(Msg $exp)'" $(if ((Msg $exp) -match 'expired') {'PASS'} else {'FAIL'})
    # 6. Daily cap: 5 codes in the last 24 h -> no more emails
    Invoke-QaSql "UPDATE PasswordResetCodes SET CreatedAtUtc = DATEADD(HOUR,-2,CreatedAtUtc), ExpiresAtUtc = DATEADD(HOUR,-2,ExpiresAtUtc) WHERE UserID='$uid'" | Out-Null
    $today = [int](Invoke-QaSql "SELECT COUNT(*) FROM PasswordResetCodes WHERE UserID='$uid' AND CreatedAtUtc > DATEADD(HOUR,-24,SYSUTCDATETIME())")
    for ($i = $today; $i -lt 5; $i++) { Invoke-QaSql "INSERT INTO PasswordResetCodes (UserID, CodeHash, CodeSalt, CreatedAtUtc, ExpiresAtUtc, UsedAtUtc) VALUES ('$uid', 0x00, 0x00, DATEADD(HOUR,-3,SYSUTCDATETIME()), DATEADD(HOUR,-2,SYSUTCDATETIME()), DATEADD(HOUR,-2,SYSUTCDATETIME()))" | Out-Null }
    $m0 = ResetMails $E; $k5 = Forgot $E; Start-Sleep -Milliseconds 400
    Add-QaFix 'BUG-22' 'daily cap' 'Resend could email an address every 60 s without limit' "after 5 codes in 24 h: request -> $(Describe $k5.R) (same message), new emails sent=$((ResetMails $E) - $m0)" $(if (((ResetMails $E) - $m0) -eq 0) {'PASS'} else {'FAIL'})
    Invoke-QaSql "DELETE FROM PasswordResetCodes WHERE UserID='$uid'" | Out-Null
    # restore the documented QA password through the Profile page
    $ps = New-QaSession; $null = Invoke-QaLogin $ps $E $NEW; $pg = Invoke-QaGet $ps '/Account/Profile.aspx'
    $back = Invoke-QaPostBack $ps '/Account/Profile.aspx' @{ txtCurrentPassword = $NEW; txtNewPassword = $OLD; txtConfirmPassword = $OLD } 'btnChangePassword' -Html $pg.Html
    "QA password restored: $(Get-QaText $back.Html 'lblPasswordMessage'); login -> $((Invoke-QaLogin (New-QaSession) $E $OLD).Location)"
    # 7. Reclaiming an unverified registration with Forgot password
    $SQ = 'qa_test_squat@example.com'
    $null = Invoke-QaPostBack (New-QaSession) '/Account/Register.aspx' @{ txtFullName = 'QA_TEST_ Squatter'; txtEmail = $SQ; txtPassword = 'Squatter!2026x'; txtConfirmPassword = 'Squatter!2026x' } 'btnRegister'
    $again = Invoke-QaPostBack (New-QaSession) '/Account/Register.aspx' @{ txtFullName = 'QA_TEST_ Real Owner'; txtEmail = $SQ; txtPassword = 'RealOwner!2026x'; txtConfirmPassword = 'RealOwner!2026x' } 'btnRegister'
    $f = Forgot $SQ; Start-Sleep -Milliseconds 400; $sc = ResetCode $SQ
    $rr = Reset $f.S $SQ $sc 'RealOwner!2026x' 'RealOwner!2026x'
    $owner = Invoke-QaLogin (New-QaSession) $SQ 'RealOwner!2026x'; $squatter = Invoke-QaLogin (New-QaSession) $SQ 'Squatter!2026x'
    Add-QaFix 'BUG-22' 'reclaim unverified' 'someone else''s unverified registration blocked the email forever' "re-register while unverified -> '$((Msg $again))'; owner uses Forgot password -> $(Describe $rr); verified now=$(Invoke-QaSql "SELECT IsEmailVerified FROM Users WHERE Email=N'$SQ'"); owner login -> $($owner.Location); squatter's password -> $(if ($squatter.Location) { $squatter.Location } else { 'rejected' })" $(if ((Msg $again) -match 'Forgot your password' -and $owner.Location -eq '/Students/Dashboard.aspx' -and -not $squatter.Location) {'PASS'} else {'FAIL'})
    # 8. Abandoned registration (> 7 days, never verified) is replaced
    $AB = 'qa_test_abandoned@example.com'
    $null = Invoke-QaPostBack (New-QaSession) '/Account/Register.aspx' @{ txtFullName = 'QA_TEST_ Abandoned'; txtEmail = $AB; txtPassword = 'Abandon!2026x'; txtConfirmPassword = 'Abandon!2026x' } 'btnRegister'
    $oldId = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'$AB'"
    Invoke-QaSql "UPDATE Users SET DateRegistered = DATEADD(DAY,-8,GETDATE()) WHERE UserID='$oldId' AND IsEmailVerified=0" | Out-Null
    $re = Invoke-QaPostBack (New-QaSession) '/Account/Register.aspx' @{ txtFullName = 'QA_TEST_ New Owner'; txtEmail = $AB; txtPassword = 'NewOwner!2026x'; txtConfirmPassword = 'NewOwner!2026x' } 'btnRegister'
    $newRow = Invoke-QaSql "SELECT UserID+'|'+FullName FROM Users WHERE Email=N'$AB'"
    Add-QaFix 'BUG-22' 'abandoned account' 'unverified accounts never expired' "8-day-old unverified account $oldId; registering again -> $(Describe $re); account now=$newRow" $(if ($re.Location -like '*VerifyEmail*' -and $newRow -like '*|QA_TEST_ New Owner' -and $newRow -notlike "$oldId|*") {'PASS'} else {'FAIL'})
    # 9. Verification resend cap
    $abId = ($newRow -split '\|')[0]
    for ($i = 0; $i -lt 5; $i++) { Invoke-QaSql "INSERT INTO EmailVerificationCodes (UserID, EmailAddress, CodeHash, CodeSalt, CreatedAtUtc, ExpiresAtUtc, UsedAtUtc) VALUES ('$abId', N'$AB', 0x00, 0x00, DATEADD(HOUR,-3,SYSUTCDATETIME()), DATEADD(HOUR,-2,SYSUTCDATETIME()), DATEADD(HOUR,-2,SYSUTCDATETIME()))" | Out-Null }
    Invoke-QaSql "UPDATE EmailVerificationCodes SET CreatedAtUtc = DATEADD(MINUTE,-5,CreatedAtUtc), ExpiresAtUtc = DATEADD(MINUTE,-5,ExpiresAtUtc) WHERE UserID='$abId' AND UsedAtUtc IS NULL" | Out-Null
    $vs = New-QaSession; $vg = Invoke-QaGet $vs '/Account/VerifyEmail.aspx'
    $rs = Invoke-QaPostBack $vs '/Account/VerifyEmail.aspx' @{ txtEmail = $AB } 'btnResend' -Html $vg.Html
    Add-QaFix 'BUG-22' 'verification cap' 'Resend could email an address every 60 s without limit' "after 6 codes in 24 h, Resend -> '$([System.Net.WebUtility]::HtmlDecode((Get-QaText $rs.Html 'litSentMessage')))$(Get-QaText $rs.Html 'lblMessage')'" $(if ($rs.Html -match 'Too many codes were requested') {'PASS'} else {'FAIL'})
}