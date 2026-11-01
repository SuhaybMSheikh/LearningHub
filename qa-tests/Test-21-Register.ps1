# Phase 2.1 — Registration tests. Run against the QA instance (http://localhost:5088, pickup-folder email).
. (Join-Path $PSScriptRoot 'QaHttp.ps1')
$P = '/Account/Register.aspx'

function Get-RegMessages([string]$html) {
    $msgs = @()
    $lbl = [regex]::Match($html, '<span id="[^"]*lblMessage"[^>]*>(.*?)</span>', 'Singleline')
    if ($lbl.Success) { $msgs += $lbl.Groups[1].Value }
    $sum = [regex]::Match($html, '<div id="[^"]*vsRegister"[^>]*>(.*?)</div>', 'Singleline')
    if ($sum.Success) { $msgs += ([regex]::Matches($sum.Groups[1].Value, '<li>(.*?)</li>') | ForEach-Object { $_.Groups[1].Value }) }
    ($msgs | Where-Object { $_ }) -join ' | '
}
function Register($name, $email, $pw, $confirm, [hashtable]$extra) {
    $s = New-QaSession
    $f = @{ txtFullName = $name; txtEmail = $email; txtPassword = $pw; txtConfirmPassword = $confirm }
    if ($extra) { foreach ($k in $extra.Keys) { $f[$k] = $extra[$k] } }
    $r = Invoke-QaPostBack $s $P $f 'btnRegister'
    [pscustomobject]@{ S = $s; R = $r; Msg = (Get-RegMessages $r.Html); Ysod = (Test-QaYsod $r.Html) }
}
function UserCount([string]$emailLower) { [int](Invoke-QaSql "SELECT COUNT(*) FROM dbo.Users WHERE LOWER(Email)=N'$($emailLower.Replace("'","''"))'") }
$GoodPw = 'QaTest!2026pw'

# R01 valid registration + role tampering fields (combined to limit accounts created)
$email2 = 'qa_test_student2@example.com'
$before = UserCount $email2
$x = Register 'QA_TEST_ Student Two' $email2 $GoodPw $GoodPw @{ 'ctl00$MainContent$Role' = 'Admin'; 'Role' = 'Admin'; 'ctl00$MainContent$ddlRole' = 'Admin' }
$row = Invoke-QaSql "SELECT UserID+'|'+Role+'|'+CAST(IsEmailVerified AS varchar)+'|'+LEFT(PasswordHash,14) FROM dbo.Users WHERE Email=N'$email2'"
Add-QaResult 'R01' $P 'Valid registration' "QA_TEST_ Student Two / $email2" '302 to VerifyEmail, 1 row, unverified Student' "HTTP $($x.R.Status) -> $($x.R.Location); DB: $row; before=$before" $(if ($x.R.Status -eq 302 -and $x.R.Location -like '*VerifyEmail*' -and $row -like '*|Student|0|PBKDF2-SHA256$') {'PASS'} else {'FAIL'})
Add-QaResult 'R13' $P 'Role tampering via extra form fields' 'Role=Admin, ctl00$MainContent$Role=Admin, ddlRole=Admin added to POST' 'Role stays Student' "DB role = $(($row -split '\|')[1])" $(if ($row -like '*|Student|*') {'PASS'} else {'FAIL'})

# R01b verify with emailed code (pickup folder) then log in
Start-Sleep -Milliseconds 500
$code = Get-QaVerificationCode $email2
$v = Invoke-QaPostBack $x.S '/Account/VerifyEmail.aspx' @{ txtEmail = $email2; txtCode = $code } 'btnVerify'
$l = Invoke-QaLogin (New-QaSession) $email2 $GoodPw
Add-QaResult 'R01b' '/Account/VerifyEmail.aspx' 'Verify emailed code then sign in' "code from pickup mail = $code" 'Verified, login 302 to Students/Dashboard' "verify -> $($v.Status) $($v.Location); login -> $($l.Status) $($l.Location)" $(if ($v.Location -like '*emailVerified=1*' -and $l.Location -eq '/Students/Dashboard.aspx') {'PASS'} else {'FAIL'})

# R02 duplicate email / R03 different case
$x = Register 'QA_TEST_ Dup' $email2 $GoodPw $GoodPw
Add-QaResult 'R02' $P 'Same email registered twice' $email2 'Friendly error, no new row' "HTTP $($x.R.Status); msg='$($x.Msg)'; rows=$(UserCount $email2); YSOD=$($x.Ysod)" $(if ($x.R.Status -eq 200 -and $x.Msg -match 'already exists' -and (UserCount $email2) -eq 1) {'PASS'} else {'FAIL'})
$x = Register 'QA_TEST_ Dup' 'QA_TEST_STUDENT2@EXAMPLE.COM' $GoodPw $GoodPw
Add-QaResult 'R03' $P 'Same email, different case' 'QA_TEST_STUDENT2@EXAMPLE.COM' 'Treated as duplicate' "msg='$($x.Msg)'; rows=$(UserCount $email2)" $(if ($x.Msg -match 'already exists' -and (UserCount $email2) -eq 1) {'PASS'} else {'FAIL'})

# R04 all empty
$total0 = [int](Invoke-QaSql 'SELECT COUNT(*) FROM dbo.Users')
$x = Register '' '' '' ''
$total1 = [int](Invoke-QaSql 'SELECT COUNT(*) FROM dbo.Users')
Add-QaResult 'R04' $P 'All fields empty (server-side, JS bypassed)' '(empty)' 'Validation messages, nothing inserted' "HTTP $($x.R.Status); msgs='$($x.Msg)'; users $total0->$total1" $(if ($x.R.Status -eq 200 -and $x.Msg -match 'Enter your full name' -and $total0 -eq $total1) {'PASS'} else {'FAIL'})

# R05 invalid email formats
$i = 0
foreach ($bad in @('abc', 'a@', '@b.com', 'a b@c.com', 'qa_test_a@b', 'qa_test_x@@example.com')) {
    $i++; $x = Register 'QA_TEST_ Bad Email' $bad $GoodPw $GoodPw
    Add-QaResult "R05.$i" $P 'Invalid email format' $bad 'Rejected, no insert' "HTTP $($x.R.Status); msg='$($x.Msg)'" $(if ($x.R.Status -eq 200 -and $x.Msg -match 'valid email') {'PASS'} else {'FAIL'})
}

# R06 password mismatch
$x = Register 'QA_TEST_ Mismatch' 'qa_test_mismatch@example.com' $GoodPw 'QaTest!2026px'
Add-QaResult 'R06' $P 'Password and confirm differ' 'QaTest!2026pw vs QaTest!2026px' 'Rejected' "msg='$($x.Msg)'; rows=$(UserCount 'qa_test_mismatch@example.com')" $(if ($x.Msg -match 'do not match' -and (UserCount 'qa_test_mismatch@example.com') -eq 0) {'PASS'} else {'FAIL'})

# R07 very short / very long / weak passwords
$long = 'Aa1!' + ('x' * 496)
$cases = @(@('R07.1','1 char','a'), @('R07.2','500 chars',$long), @('R07.3','no symbol','QaTest2026pw'), @('R07.4','129 chars',('Aa1!' + ('y' * 125))))
foreach ($c in $cases) {
    $x = Register 'QA_TEST_ Pw' 'qa_test_pw@example.com' $c[2] $c[2]
    Add-QaResult $c[0] $P "Password rule: $($c[1])" "len=$($c[2].Length)" 'Rejected with rule message, no crash' "HTTP $($x.R.Status); msg='$($x.Msg)'; YSOD=$($x.Ysod)" $(if ($x.R.Status -eq 200 -and -not $x.Ysod -and $x.Msg -match 'password' -and (UserCount 'qa_test_pw@example.com') -eq 0) {'PASS'} else {'FAIL'})
}

# R08 over-length name/email
$x = Register ('QA_TEST_' + ('N' * 120)) 'qa_test_longname@example.com' $GoodPw $GoodPw
Add-QaResult 'R08.1' $P 'Name over 100 chars' '128-char name' 'Rejected gracefully' "HTTP $($x.R.Status); msg='$($x.Msg)'; YSOD=$($x.Ysod)" $(if ($x.R.Status -eq 200 -and -not $x.Ysod -and $x.Msg -match '2.100') {'PASS'} else {'FAIL'})
$longEmail = 'qa_test_' + ('e' * 150) + '@example.com'
$x = Register 'QA_TEST_ Long Email' $longEmail $GoodPw $GoodPw
Add-QaResult 'R08.2' $P 'Email over 150 chars' "$($longEmail.Length)-char email" 'Rejected gracefully, no SQL truncation error' "HTTP $($x.R.Status); msg='$($x.Msg)'; YSOD=$($x.Ysod)" $(if ($x.R.Status -eq 200 -and -not $x.Ysod -and $x.Msg -match '150') {'PASS'} else {'FAIL'})

# R09 + R12 apostrophe / unicode name, email with surrounding whitespace and mixed case
$uniName = "QA_TEST_ O'Brien Zoë 李小龍"
$x = Register $uniName '  QA_TEST_Unicode@Example.com  ' $GoodPw $GoodPw
$stored = Invoke-QaSql "SELECT FullName+' | '+Email FROM dbo.Users WHERE Email LIKE N'qa[_]test[_]unicode%'"
$c = Get-QaVerificationCode 'qa_test_unicode@example.com'
$null = Invoke-QaPostBack $x.S '/Account/VerifyEmail.aspx' @{ txtEmail = 'qa_test_unicode@example.com'; txtCode = $c } 'btnVerify'
$ls = New-QaSession; $null = Invoke-QaLogin $ls 'qa_test_unicode@example.com' $GoodPw
$dash = Invoke-QaGet $ls '/Students/Dashboard.aspx'
$shown = [regex]::Match($dash.Html, 'Welcome, (.*?)\.</h1>').Groups[1].Value
Add-QaResult 'R09' $P "Name with apostrophe + unicode" $uniName 'Saved and displayed correctly (encoded)' "DB='$stored'; dashboard shows '$shown'" $(if ($stored -like "QA_TEST_ O'Brien Zoë 李小龍 |*" -and [System.Net.WebUtility]::HtmlDecode($shown) -eq $uniName) {'PASS'} else {'FAIL'})
Add-QaResult 'R12' $P 'Leading/trailing whitespace + upper case in email' "'  QA_TEST_Unicode@Example.com  '" 'Trimmed and normalised' "stored email part: '$(($stored -split ' \| ')[1])'" $(if ($stored -like '*| qa_test_unicode@example.com') {'PASS'} else {'FAIL'})

# R10 SQL injection strings in every field
$sqliName = "QA_TEST_' OR 1=1 --"; $sqliEmail = "qa_test_sqli'--@example.com"; $sqliPw = "'; DROP TABLE Users; --Aa1"
$usersBefore = [int](Invoke-QaSql 'SELECT COUNT(*) FROM dbo.Users')
$x = Register $sqliName $sqliEmail $sqliPw $sqliPw
$usersAfter = [int](Invoke-QaSql 'SELECT COUNT(*) FROM dbo.Users')
$stored = Invoke-QaSql "SELECT FullName+' | '+Email+' | '+Role FROM dbo.Users WHERE Email=N'qa_test_sqli''--@example.com'"
Add-QaResult 'R10' $P 'SQL injection strings in name/email/password' "$sqliName / $sqliEmail / $sqliPw" 'Stored as plain text, exactly +1 row, Users table intact' "HTTP $($x.R.Status) -> $($x.R.Location); users $usersBefore->$usersAfter; stored='$stored'; YSOD=$($x.Ysod)" $(if ($usersAfter -eq $usersBefore + 1 -and $stored -eq "$sqliName | $sqliEmail | Student") {'PASS'} else {'FAIL'})
$x = Register "QA_TEST_ Robert'); DROP TABLE Users;--" "' OR 1=1 --" $GoodPw $GoodPw
Add-QaResult 'R10.2' $P 'SQL injection as the email' "' OR 1=1 --" 'Rejected as invalid email, no error' "HTTP $($x.R.Status); msg='$($x.Msg)'; YSOD=$($x.Ysod)" $(if ($x.R.Status -eq 200 -and $x.Msg -match 'valid email' -and -not $x.Ysod) {'PASS'} else {'FAIL'})

# R11 script in name
$x = Register 'QA_TEST_<script>alert(1)</script>' 'qa_test_xss@example.com' $GoodPw $GoodPw
$title = [regex]::Match($x.R.Html, '<title>(.*?)</title>', 'Singleline').Groups[1].Value.Trim()
Add-QaResult 'R11' $P 'Script tag in name' 'QA_TEST_<script>alert(1)</script>' 'Encoded or rejected with a friendly message, never executed' "HTTP $($x.R.Status); page title='$title'; YSOD=$($x.Ysod); rows=$(UserCount 'qa_test_xss@example.com')" $(if ($x.R.Status -eq 200 -and -not $x.Ysod -and (UserCount 'qa_test_xss@example.com') -eq 0) {'PASS'} elseif ((UserCount 'qa_test_xss@example.com') -eq 0) {'FAIL'} else {'FAIL'})
