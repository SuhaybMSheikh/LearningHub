# Phase 2.2 — Login / logout / session tests (QA instance).
. (Join-Path $PSScriptRoot 'QaHttp.ps1')
$P = '/Account/Login.aspx'
$Stu = @('tp078889@mail.apu.edu.my', 'Tp078889@2410'); $Adm = @('admin@learninghub.local', 'AdminTest!2026')
$Qa2 = @('qa_test_student2@example.com', 'QaTest!2026pw')
function LoginMsg($r) {
    $m = @(); $l = [regex]::Match($r.Html, '<span id="[^"]*lblMessage"[^>]*>(.*?)</span>', 'Singleline'); if ($l.Success) { $m += $l.Groups[1].Value }
    $m += ([regex]::Matches($r.Html, '<span id="[^"]*_(?:rfv|rev)\w+" class="field-error">(.*?)</span>') | ForEach-Object { $_.Groups[1].Value })
    ($m | Where-Object { $_ }) -join ' | '
}

# L01/L02 valid logins + nav per role
foreach ($c in @(@('L01', $Stu, '/Students/Dashboard.aspx', 'Student'), @('L02', $Adm, '/Admin/Dashboard.aspx', 'Admin'))) {
    $s = New-QaSession; $r = Invoke-QaLogin $s $c[1][0] $c[1][1]; $d = Invoke-QaGet $s $r.Location
    $nav = [regex]::Match($d.Html, '<nav[^>]*>(.*?)</nav>', 'Singleline').Groups[1].Value
    $links = ([regex]::Matches($nav, '>([^<>]+)</a>') | ForEach-Object { $_.Groups[1].Value.Trim() }) -join ','
    $ok = $r.Location -eq $c[2] -and $d.Status -eq 200 -and $(if ($c[3] -eq 'Admin') { $links -match 'Admin' -and $links -notmatch 'Dashboard' } else { $links -match 'Dashboard' -and $links -notmatch 'Admin' })
    Add-QaResult $c[0] $P "Valid $($c[3]) login" $c[1][0] "Redirect to $($c[2]); role nav" "302 -> $($r.Location); landing $($d.Status); nav=[$links]" $(if ($ok) {'PASS'} else {'FAIL'})
}

# L03 wrong password (valid email) vs L04 non-existent email: same message; timing comparison
$tWrong = @(); $tNone = @(); $msgWrong = ''; $msgNone = ''
for ($i = 1; $i -le 4; $i++) {
    $s = New-QaSession; $null = Invoke-QaGet $s $P
    $sw = [Diagnostics.Stopwatch]::StartNew(); $r = Invoke-QaPostBack $s $P @{ txtEmail = $Qa2[0]; txtPassword = "WrongPass!$i" } 'btnLogin' -Html $s.LastHtml; $sw.Stop(); $tWrong += $sw.ElapsedMilliseconds; $msgWrong = LoginMsg $r; $wrongStatus = $r.Status
    $s = New-QaSession; $null = Invoke-QaGet $s $P
    $sw = [Diagnostics.Stopwatch]::StartNew(); $r = Invoke-QaPostBack $s $P @{ txtEmail = "qa_test_nobody$i@example.com"; txtPassword = "WrongPass!$i" } 'btnLogin' -Html $s.LastHtml; $sw.Stop(); $tNone += $sw.ElapsedMilliseconds; $msgNone = LoginMsg $r
}
$null = Invoke-QaLogin (New-QaSession) $Qa2[0] $Qa2[1]   # successful login clears the throttle counter
$avgW = [int]($tWrong | Measure-Object -Average).Average; $avgN = [int]($tNone | Measure-Object -Average).Average
Add-QaResult 'L03' $P 'Wrong password for valid email' "$($Qa2[0]) / WrongPass!n" 'Generic error, not logged in' "HTTP $wrongStatus; msg='$msgWrong'" $(if ($msgWrong -eq 'The email or password is incorrect.') {'PASS'} else {'FAIL'})
Add-QaResult 'L04' $P 'Non-existent email: same message' 'qa_test_nobodyN@example.com' 'Identical generic error' "msg='$msgNone'" $(if ($msgNone -eq $msgWrong) {'PASS'} else {'FAIL'})
Add-QaResult 'L04.t' $P 'Non-existent email: response time (enumeration side channel)' '4 requests each' 'Similar response time' "avg existing-email+wrong-pw=${avgW}ms [$($tWrong -join ',')]; avg unknown-email=${avgN}ms [$($tNone -join ',')]" $(if ([math]::Abs($avgW - $avgN) -lt 100) {'PASS'} else {'FAIL'})

# L05 empty fields
$s = New-QaSession; $r = Invoke-QaPostBack $s $P @{ txtEmail = ''; txtPassword = '' } 'btnLogin'
Add-QaResult 'L05' $P 'Empty email and password' '(empty)' 'Validation messages, not logged in' "HTTP $($r.Status); msgs='$(LoginMsg $r)'" $(if ($r.Status -eq 200 -and (LoginMsg $r) -match 'Enter your email' -and (LoginMsg $r) -match 'Enter your password') {'PASS'} else {'FAIL'})

# L06 SQL injection
$i = 0
foreach ($c in @(@("' OR '1'='1", "' OR '1'='1"), @("admin@learninghub.local' --", 'x'), @('admin@learninghub.local', "' OR '1'='1"))) {
    $i++; $s = New-QaSession; $r = Invoke-QaPostBack $s $P @{ txtEmail = $c[0]; txtPassword = $c[1] } 'btnLogin'
    Add-QaResult "L06.$i" $P 'SQL injection in login' "email=$($c[0]) pw=$($c[1])" 'Login fails, no error' "HTTP $($r.Status) loc=$($r.Location); msg='$(LoginMsg $r)'; YSOD=$(Test-QaYsod $r.Html)" $(if ($r.Status -eq 200 -and -not $r.Location -and -not (Test-QaYsod $r.Html)) {'PASS'} else {'FAIL'})
}

# L07 password case
$s = New-QaSession; $r = Invoke-QaLogin $s $Qa2[0] $Qa2[1].ToUpper()
Add-QaResult 'L07' $P 'Correct password, different case' $Qa2[1].ToUpper() 'Fails' "HTTP $($r.Status) loc=$($r.Location); msg='$(LoginMsg $r)'" $(if (-not $r.Location) {'PASS'} else {'FAIL'})
$null = Invoke-QaLogin (New-QaSession) $Qa2[0] $Qa2[1]

# L08 email case / spaces
$s = New-QaSession; $r = Invoke-QaLogin $s 'TP078889@MAIL.APU.EDU.MY' $Stu[1]
Add-QaResult 'L08.1' $P 'Email in different case' 'TP078889@MAIL.APU.EDU.MY' 'Consistent (case-insensitive) login' "302 -> $($r.Location)" $(if ($r.Location -eq '/Students/Dashboard.aspx') {'PASS'} else {'FAIL'})
$s = New-QaSession; $r = Invoke-QaLogin $s ('  ' + $Stu[0] + '  ') $Stu[1]
Add-QaResult 'L08.2' $P 'Email with surrounding spaces' "'  $($Stu[0])  '" 'Defined, consistent behaviour' "HTTP $($r.Status) loc=$($r.Location); msg='$(LoginMsg $r)'" $(if ($r.Location -eq '/Students/Dashboard.aspx' -or (LoginMsg $r) -match 'valid email') {'PASS'} else {'FAIL'})

# L09 Login page while logged in
$s = New-QaSession; $null = Invoke-QaLogin $s $Stu[0] $Stu[1]; $r = Invoke-QaGet $s $P
$r2 = Invoke-QaGet $s '/Account/Register.aspx'
Add-QaResult 'L09' $P 'Open Login/Register while logged in' 'Student session' 'Redirect to dashboard' "Login -> $($r.Status) $($r.Location); Register -> $($r2.Status) $($r2.Location)" $(if ($r.Location -eq '/Students/Dashboard.aspx' -and $r2.Location -eq '/Students/Dashboard.aspx') {'PASS'} else {'FAIL'})

# L10 Logout then protected URL; cache headers for Back button
$d = Invoke-QaGet $s '/Students/MyMealPlans.aspx'
$cc = "$($d.Headers.CacheControl)"; $pragma = "$($d.Headers.Pragma)"
$lo = Invoke-QaGet $s '/Account/Logout.aspx'
$after = Invoke-QaGet $s '/Students/MyMealPlans.aspx'
$cookiesLeft = ($s.Cookies.GetCookies([Uri]$QaBase) | ForEach-Object { $_.Name }) -join ','
Add-QaResult 'L10' '/Account/Logout.aspx' 'Logout then revisit protected URL' 'GET Logout, then GET /Students/MyMealPlans.aspx' 'Redirect to login; protected pages sent no-store' "protected Cache-Control='$cc' Pragma='$pragma'; logout -> $($lo.Status) $($lo.Location); revisit -> $($after.Status) $($after.Location); cookies left=[$cookiesLeft]" $(if ($after.Location -like '*Login.aspx*' -and $cc -match 'no-store') {'PASS'} else {'FAIL'})

# L11 session expiry simulations
$s = New-QaSession; $null = Invoke-QaLogin $s $Stu[0] $Stu[1]
$auth = $s.Cookies.GetCookies([Uri]$QaBase) | Where-Object { $_.Name -like '.LearningHub*' }
$s2 = New-QaSession; $s2.Cookies.Add([Uri]$QaBase, (New-Object System.Net.Cookie($auth.Name, $auth.Value, '/')))
$r = Invoke-QaGet $s2 '/Students/Dashboard.aspx'
Add-QaResult 'L11.1' '/Students/Dashboard.aspx' 'Session cookie lost, auth cookie kept (app pool recycle / session timeout)' 'only auth cookie sent' 'No crash; either re-hydrated or redirected' "HTTP $($r.Status) loc=$($r.Location); YSOD=$(Test-QaYsod $r.Html)" $(if (($r.Status -eq 200 -or $r.Location -like '*Login*') -and -not (Test-QaYsod $r.Html)) {'PASS'} else {'FAIL'})
$sid = $s.Cookies.GetCookies([Uri]$QaBase) | Where-Object { $_.Name -eq 'ASP.NET_SessionId' }
$s3 = New-QaSession; $s3.Cookies.Add([Uri]$QaBase, (New-Object System.Net.Cookie($sid.Name, $sid.Value, '/')))
$r = Invoke-QaGet $s3 '/Students/Dashboard.aspx'
Add-QaResult 'L11.2' '/Students/Dashboard.aspx' 'Auth cookie cleared, session cookie kept' 'only ASP.NET_SessionId sent' 'Redirect to login (session alone is not enough)' "HTTP $($r.Status) loc=$($r.Location)" $(if ($r.Location -like '*Login*') {'PASS'} else {'FAIL'})
$r = Invoke-QaGet (New-QaSession) '/Students/Dashboard.aspx'
Add-QaResult 'L11.3' '/Students/Dashboard.aspx' 'No cookies at all (expired)' 'none' 'Redirect to login' "HTTP $($r.Status) loc=$($r.Location)" $(if ($r.Location -like '*Login*') {'PASS'} else {'FAIL'})

# L14 session fixation + cookie flags
$s = New-QaSession; $g = Invoke-QaGet $s $P
$sidBefore = ($s.Cookies.GetCookies([Uri]$QaBase) | Where-Object { $_.Name -eq 'ASP.NET_SessionId' }).Value
$r = Invoke-QaPostBack $s $P @{ txtEmail = $Stu[0]; txtPassword = $Stu[1] } 'btnLogin' -Html $g.Html
$sidAfter = ($s.Cookies.GetCookies([Uri]$QaBase) | Where-Object { $_.Name -eq 'ASP.NET_SessionId' }).Value
$setCookie = ($r.Headers.GetValues('Set-Cookie') | ForEach-Object { ($_ -split ';', 2)[0].Split('=')[0] + ';' + ($_ -split ';', 2)[1] }) -join ' || '
Add-QaResult 'L14' $P 'Session ID rotated on login? / cookie flags' 'GET login, POST login' 'New session ID after login; HttpOnly+SameSite on cookies' "sessionId changed=$($sidBefore -ne $sidAfter); Set-Cookie: $setCookie" $(if ($sidBefore -ne $sidAfter) {'PASS'} else {'FAIL'})

# L13 unverified account login -> verification
$s = New-QaSession; $r = Invoke-QaLogin $s "qa_test_sqli'--@example.com" "'; DROP TABLE Users; --Aa1"
Add-QaResult 'L13' $P 'Login to unverified account' "qa_test_sqli'--@example.com" 'Not logged in; sent to verify page' "302 -> $($r.Location)" $(if ($r.Location -like '*VerifyEmail*') {'PASS'} else {'FAIL'})

# L12 throttling (uses a QA account so no real account is locked)
$codes = @()
for ($i = 1; $i -le 6; $i++) { $r = Invoke-QaLogin (New-QaSession) 'qa_test_unicode@example.com' "Wrong!$i"; $codes += (LoginMsg $r) }
$r = Invoke-QaLogin (New-QaSession) 'qa_test_unicode@example.com' 'QaTest!2026pw'
Add-QaResult 'L12' $P 'Rapid wrong passwords (throttle)' '6 wrong then correct, same IP' 'Some lockout/backoff (recommendation)' "attempt msgs: $(($codes | Select-Object -Unique) -join ' / '); correct pw afterwards -> loc=$($r.Location) msg='$(LoginMsg $r)'" $(if ((LoginMsg $r) -match 'Too many') {'PASS'} else {'FAIL'})
