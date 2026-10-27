# Run using PowerShell 7 while IIS Express is serving the site.
# Uses the two local development accounts from Database/SeedTestAccounts.sql.
param([string]$BaseUrl = 'http://localhost:5088', [switch]$ExistingAccountsOnly,
    [string]$DatabaseConnectionString = 'Data Source=(localdb)\MSSQLLocalDB;Initial Catalog=WAPP_G4;Integrated Security=True',
    [string]$EmailPickupDirectory = $env:LEARNINGHUB_EMAIL_PICKUP_DIRECTORY,
    [string]$ExpectedLocalDemoCode = '')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Net.Http
$script:checks = 0
function New-Client {
    $handler = [System.Net.Http.HttpClientHandler]::new()
    $handler.AllowAutoRedirect = $false
    return [System.Net.Http.HttpClient]::new($handler)
}
function Get-Page($client, $path) {
    return $client.GetAsync($BaseUrl + $path).GetAwaiter().GetResult()
}
function Read-Body($response) {
    return $response.Content.ReadAsStringAsync().GetAwaiter().GetResult()
}
function Post-Form($client, $path, $values) {
    $page = Get-Page $client $path
    $html = Read-Body $page
    $fields = [System.Collections.Generic.Dictionary[string,string]]::new()
    foreach ($match in [regex]::Matches($html, '<input[^>]*type="hidden"[^>]*>')) {
        $name = [regex]::Match($match.Value, 'name="([^"]+)"').Groups[1].Value
        $value = [regex]::Match($match.Value, 'value="([^"]*)"').Groups[1].Value
        $fields[$name] = [System.Net.WebUtility]::HtmlDecode($value)
    }
    foreach ($key in $values.Keys) { $fields[$key] = $values[$key] }
    $content = [System.Net.Http.FormUrlEncodedContent]::new($fields)
    return $client.PostAsync($BaseUrl + $path, $content).GetAwaiter().GetResult()
}
function Check($condition, $message) {
    if (-not $condition) { throw "FAIL: $message" }
    $script:checks++
    Write-Host "PASS: $message"
}
function Login($client, $email, $password) {
    return Post-Form $client '/Account/Login.aspx' @{
        'ctl00$MainContent$txtEmail' = $email
        'ctl00$MainContent$txtPassword' = $password
        'ctl00$MainContent$btnLogin' = 'Sign in'
    }
}
function Register($client, $name, $email, $password, $confirm) {
    return Post-Form $client '/Account/Register.aspx' @{
        'ctl00$MainContent$txtFullName' = $name
        'ctl00$MainContent$txtEmail' = $email
        'ctl00$MainContent$txtPassword' = $password
        'ctl00$MainContent$txtConfirmPassword' = $confirm
        'ctl00$MainContent$btnRegister' = 'Create student account'
        # Attempting to submit a role must not create an administrator.
        'Role' = 'Admin'
    }
}
function Goes-To($response, $path) {
    return [int]$response.StatusCode -eq 302 -and $response.Headers.Location.OriginalString -eq $path
}
function Clear-Pickup {
    if ([string]::IsNullOrWhiteSpace($EmailPickupDirectory)) {
        throw 'Set LEARNINGHUB_EMAIL_PICKUP_DIRECTORY and start IIS Express with PickupDirectory email delivery.'
    }
    $null = New-Item -ItemType Directory -Force -Path $EmailPickupDirectory
    Get-ChildItem -LiteralPath $EmailPickupDirectory -Filter '*.eml' -File -ErrorAction SilentlyContinue |
        Remove-Item -Force
}
function Get-VerificationCode {
    for ($attempt = 0; $attempt -lt 50; $attempt++) {
        $mail = Get-ChildItem -LiteralPath $EmailPickupDirectory -Filter '*.eml' -File -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1
        if ($mail) {
            try {
                $raw = Get-Content -LiteralPath $mail.FullName -Raw
                $raw = [regex]::Replace($raw, "`r?`n[ `t]+", '')
                $match = [regex]::Match($raw, 'X-LearningHub-Verification-Code:\s*([0-9]{6})', 'IgnoreCase')
                if ($match.Success) {
                    return $match.Groups[1].Value
                }
            }
            catch { }
        }
        Start-Sleep -Milliseconds 100
    }
    throw 'A verification email was not written to the pickup directory.'
}
function Verify-EmailCode($client, $email, $code) {
    return Post-Form $client '/Account/VerifyEmail.aspx' @{
        'ctl00$MainContent$txtEmail' = $email
        'ctl00$MainContent$txtCode' = $code
        'ctl00$MainContent$btnVerify' = 'Verify email'
    }
}
function Complete-Login($client, $email, $password, $expectedDestination) {
    $response = Login $client $email $password
    Check (Goes-To $response $expectedDestination) "Verified account signs in directly for $email"
    return $response
}
function Clear-TestVerificationCodes {
    $connection = [System.Data.SqlClient.SqlConnection]::new($DatabaseConnectionString)
    try {
        $connection.Open()
        $command = $connection.CreateCommand()
        $command.CommandText = @'
DELETE c FROM dbo.EmailVerificationCodes c
JOIN dbo.Users u ON u.UserID=c.UserID
WHERE LOWER(u.Email) IN (N'admin.test@learninghub.local',N'student.test@learninghub.local');
'@
        $null = $command.ExecuteNonQuery()
    }
    finally { $connection.Dispose() }
}

$adminPaths = @('/Admin/Dashboard.aspx', '/Admin/ManageUsers.aspx', '/Admin/ManageResources.aspx',
    '/Admin/ManageDiscussions.aspx', '/Admin/ManageFood.aspx', '/Admin/AddQuiz.aspx', '/Admin/AddIngredient.aspx', '/Admin/DiscussionDetail.aspx')
$studentPaths = @('/Students/Dashboard.aspx', '/Students/LessonViewer.aspx', '/Students/Quiz.aspx',
    '/Students/QuizResult.aspx', '/Students/MealBuilder.aspx', '/Students/MyMealPlans.aspx',
    '/Students/MealPlanDetail.aspx', '/Students/Discussion.aspx', '/Students/PostDetail.aspx')
$legacyStudentPaths = @('/Students/Assessment.aspx', '/Students/AssessmentResult.aspx')
$guest = New-Client
$admin = New-Client
$student = New-Client
$registration = New-Client
$email = 'auth-check-' + [guid]::NewGuid().ToString('N') + '@learninghub.local'
$created = $false
try {
    Clear-TestVerificationCodes
    foreach ($path in ($adminPaths + $studentPaths + $legacyStudentPaths + @('/Account/Profile.aspx', '/Account/MyEnrollments.aspx'))) {
        Check (Goes-To (Get-Page $guest $path) '/Account/Login.aspx') "Guests cannot access $path"
    }
    $r = Login $guest '' ''
    Check ((Read-Body $r) -match 'Enter your email address' -and [int]$r.StatusCode -eq 200) 'Empty login rejected on server'
    $r = Login $guest (('a' * 150) + '@example.com') 'ValidPassword!2026'
    Check ((Read-Body $r) -match 'Enter a valid email') 'Overlong login email rejected on server'
    $r = Login $guest 'student.test@learninghub.local' ('P' * 129)
    Check ((Read-Body $r) -match 'no more than 128 characters') 'Overlong login password rejected on server'
    $r = Login $guest 'student.test@learninghub.local' 'WrongPassword!2026'
    Check ((Read-Body $r) -match 'The email or password is incorrect') 'Wrong password rejected'
    $r = Complete-Login $admin 'ADMIN.TEST@LEARNINGHUB.LOCAL' 'AdminTest!2026' '/Admin/Dashboard.aspx'
    $r = Get-Page $admin '/Admin/Dashboard.aspx'
    Check ((Read-Body $r) -match 'Welcome, Test Administrator' -and [int]$r.StatusCode -eq 200) 'Admin dashboard displays authenticated name'
    Check (Goes-To (Get-Page $admin '/Account/Login.aspx') '/Admin/Dashboard.aspx') 'Already signed-in admin is routed correctly'
    foreach ($path in $adminPaths) {
        Check ([int](Get-Page $admin $path).StatusCode -eq 200) "Admin can access $path"
    }
    $r = Complete-Login $student 'student.test@learninghub.local' 'StudentTest!2026' '/Students/Dashboard.aspx'
    $r = Get-Page $student '/Students/Dashboard.aspx'
    $html = Read-Body $r
    Check ($html -match 'Welcome, Test Student' -and $html -notmatch 'id="hlAdmin"') 'Student dashboard and navigation reflect student role'
    foreach ($path in $studentPaths) {
        Check ([int](Get-Page $student $path).StatusCode -eq 200) "Student can access $path"
    }
    Check (Goes-To (Get-Page $student '/Students/Assessment.aspx') '/Students/Quiz.aspx') 'Older Assessment link opens quizzes'
    Check (Goes-To (Get-Page $student '/Students/AssessmentResult.aspx') '/Students/QuizResult.aspx') 'Older Assessment Result link opens saved results'
    foreach ($path in $adminPaths) {
        Check (Goes-To (Get-Page $student $path) '/Students/Dashboard.aspx') "Students cannot access $path"
    }
    Check ($r.Headers.CacheControl.NoStore) 'Authenticated pages are not cached'
    $null = Get-Page $student '/Account/Logout.aspx'
    Check (Goes-To (Get-Page $student '/Students/Dashboard.aspx') '/Account/Login.aspx') 'Logout removes access to protected pages'

    if ($ExistingAccountsOnly) {
        Write-Output "All $script:checks existing-account checks passed. No accounts created or IDs consumed."
        return
    }

    $r = Register $registration '' '' '' ''
    Check ((Read-Body $r) -match 'Create a password' -and [int]$r.StatusCode -eq 200) 'Blank registration rejected on server'
    $r = Register $registration 'Test User' 'not-an-email' 'ValidPassword!2026' 'ValidPassword!2026'
    Check ((Read-Body $r) -match 'Enter a valid email address') 'Malformed email rejected on server'
    $r = Register $registration 'Test User' $email 'weak' 'weak'
    Check ((Read-Body $r) -match 'password must meet all') 'Weak password rejected on server'
    $r = Register $registration 'Test User' $email 'ValidPassword!2026' 'DifferentPassword!2026'
    Check ((Read-Body $r) -match 'passwords do not match') 'Mismatched passwords rejected on server'
    $r = Register $registration 'Test User' $email 'ValidPassword!2026' ''
    Check ((Read-Body $r) -match 'Confirm your password') 'Missing password confirmation rejected'
    $r = Register $registration 'Test User' 'STUDENT.TEST@LEARNINGHUB.LOCAL' 'ValidPassword!2026' 'ValidPassword!2026'
    Check ((Read-Body $r) -match 'account with that email already exists') 'Duplicate email rejected case insensitively'
    $r = Register $registration '   ' $email 'ValidPassword!2026' 'ValidPassword!2026'
    Check ([int]$r.StatusCode -eq 200) 'Whitespace-only name rejected'
    $r = Register $registration '1234 !!!' $email 'ValidPassword!2026' 'ValidPassword!2026'
    Check ((Read-Body $r) -match 'at least one letter') 'Name without letters rejected on server'
    $r = Register $registration ('N' * 101) $email 'ValidPassword!2026' 'ValidPassword!2026'
    Check ([int]$r.StatusCode -eq 200) 'Overlong name rejected'
    if ([string]::IsNullOrWhiteSpace($ExpectedLocalDemoCode)) { Clear-Pickup }
    $r = Register $registration 'Authentication Check' $email 'ValidPassword!2026' 'ValidPassword!2026'
    $created = if ([string]::IsNullOrWhiteSpace($ExpectedLocalDemoCode)) {
        Goes-To $r '/Account/VerifyEmail.aspx?sent=1'
    } else {
        Goes-To $r '/Account/VerifyEmail.aspx?demo=1'
    }
    Check $created 'Valid registration creates an unverified student and opens code verification'
    if ([string]::IsNullOrWhiteSpace($ExpectedLocalDemoCode)) {
        $verificationCode = Get-VerificationCode
        Check ($verificationCode -match '^[0-9]{6}$') 'Registration email contains a six-digit verification code'
    }
    else {
        $verificationCode = $ExpectedLocalDemoCode
        $demoBody = Read-Body (Get-Page $registration '/Account/VerifyEmail.aspx?demo=1')
        Check ($verificationCode -match '^[0-9]{6}$' -and $demoBody -match 'Local demo mode is active' -and
            $demoBody -match [regex]::Escape($verificationCode)) 'Local debug fallback displays its account verification code'
    }
    $r = Login $registration $email 'ValidPassword!2026'
    Check (Goes-To $r '/Account/VerifyEmail.aspx?recent=1') 'Unverified student is sent to code verification instead of signing in'
    Check (Goes-To (Get-Page $registration '/Students/Dashboard.aspx') '/Account/Login.aspx') 'Unverified student cannot access protected pages'
    $wrongCode = if ($verificationCode -eq '999999') { '888888' } else { '999999' }
    $r = Verify-EmailCode $registration $email $wrongCode
    Check ([int]$r.StatusCode -eq 200 -and (Read-Body $r) -match 'verification code is incorrect') 'Incorrect verification code is rejected'
    $r = Verify-EmailCode $registration $email $verificationCode
    Check (Goes-To $r '/Account/Login.aspx?emailVerified=1') 'Correct verification code verifies the account and returns to login'
    Check (Goes-To (Get-Page $registration '/Students/Dashboard.aspx') '/Account/Login.aspx') 'Email verification does not create an authenticated session'
    $r = Verify-EmailCode $registration $email $verificationCode
    $reuseBody = Read-Body $r
    Check ([int]$r.StatusCode -eq 200 -and $reuseBody -match 'verification code') 'A verification code cannot be reused'
    $r = Login $registration $email 'ValidPassword!2026'
    Check (Goes-To $r '/Students/Dashboard.aspx') 'Verified student signs in with email and password despite submitted Admin role'
    $null = Get-Page $registration '/Account/Logout.aspx'
    $r = Login $registration $email 'ValidPassword!2026'
    Check (Goes-To $r '/Students/Dashboard.aspx') 'Later sign-ins require only email and password'
    for ($attempt = 0; $attempt -lt 6; $attempt++) {
        $r = Login $guest $email 'WrongPassword!2026'
    }
    Check ((Read-Body $r) -match 'Too many unsuccessful attempts') 'Repeated incorrect logins are throttled'
    Write-Output "All $script:checks authentication checks passed."
}
finally {
    $guest.Dispose(); $admin.Dispose(); $student.Dispose(); $registration.Dispose()
    try { Clear-TestVerificationCodes } catch { Write-Warning "Could not remove test verification codes: $($_.Exception.Message)" }
    if ($created) {
        # Delete only the uniquely named disposable account created by this run.
        $connection = [System.Data.SqlClient.SqlConnection]::new($DatabaseConnectionString)
        try {
            $connection.Open()
            $command = $connection.CreateCommand()
            $command.CommandText = "DELETE FROM dbo.Users WHERE Email = @Email AND FullName = N'Authentication Check' AND Role = N'Student'"
            $null = $command.Parameters.AddWithValue('@Email', $email)
            $count = $command.ExecuteNonQuery()
            Write-Output "Removed $count disposable authentication test account."
        }
        finally { $connection.Dispose() }
    }
}
