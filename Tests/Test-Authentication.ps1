# Run using PowerShell 7 while IIS Express is serving the site.
# Uses the two local development accounts from Database/SeedTestAccounts.sql.
param([string]$BaseUrl = 'http://localhost:5088', [switch]$ExistingAccountsOnly,
    [string]$DatabaseConnectionString = 'Data Source=(localdb)\MSSQLLocalDB;Initial Catalog=WAPP_G4;Integrated Security=True')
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
    Write-Output "PASS: $message"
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
    foreach ($path in ($adminPaths + $studentPaths + $legacyStudentPaths + @('/Account/Profile.aspx', '/Account/MyEnrollments.aspx', '/Account/MyProgress.aspx'))) {
        Check (Goes-To (Get-Page $guest $path) '/Account/Login.aspx') "Guests cannot access $path"
    }
    $r = Login $guest '' ''
    Check ((Read-Body $r) -match 'Enter your email address' -and [int]$r.StatusCode -eq 200) 'Empty login rejected on server'
    $r = Login $guest 'student.test@learninghub.local' 'WrongPassword!2026'
    Check ((Read-Body $r) -match 'The email or password is incorrect') 'Wrong password rejected'
    $r = Login $admin 'ADMIN.TEST@LEARNINGHUB.LOCAL' 'AdminTest!2026'
    Check (Goes-To $r '/Admin/Dashboard.aspx') 'Admin login redirects to admin dashboard; email is case insensitive'
    $r = Get-Page $admin '/Admin/Dashboard.aspx'
    Check ((Read-Body $r) -match 'Welcome, Test Administrator' -and [int]$r.StatusCode -eq 200) 'Admin dashboard displays authenticated name'
    Check (Goes-To (Get-Page $admin '/Account/Login.aspx') '/Admin/Dashboard.aspx') 'Already signed-in admin is routed correctly'
    Check ([int](Get-Page $admin '/Account/MyProgress.aspx').StatusCode -eq 200) 'Admin can view own progress'
    foreach ($path in $adminPaths) {
        Check ([int](Get-Page $admin $path).StatusCode -eq 200) "Admin can access $path"
    }
    $r = Login $student 'student.test@learninghub.local' 'StudentTest!2026'
    Check (Goes-To $r '/Students/Dashboard.aspx') 'Student login redirects to student dashboard'
    $r = Get-Page $student '/Students/Dashboard.aspx'
    $html = Read-Body $r
    Check ($html -match 'Welcome, Test Student' -and $html -notmatch 'id="hlAdmin"') 'Student dashboard and navigation reflect student role'
    foreach ($path in $studentPaths) {
        Check ([int](Get-Page $student $path).StatusCode -eq 200) "Student can access $path"
    }
    Check (Goes-To (Get-Page $student '/Students/Assessment.aspx') '/Students/Quiz.aspx') 'Older Assessment link opens quizzes'
    Check ([int](Get-Page $student '/Account/MyProgress.aspx').StatusCode -eq 200) 'Student can view own progress'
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
    $r = Register $registration ('N' * 101) $email 'ValidPassword!2026' 'ValidPassword!2026'
    Check ([int]$r.StatusCode -eq 200) 'Overlong name rejected'
    $r = Register $registration 'Authentication Check' $email 'ValidPassword!2026' 'ValidPassword!2026'
    $created = Goes-To $r '/Account/Login.aspx?registered=1'
    Check $created 'Valid registration succeeds with a sign-in confirmation'
    $r = Login $registration $email 'ValidPassword!2026'
    Check (Goes-To $r '/Students/Dashboard.aspx') 'New account logs in as student despite submitted Admin role'
    for ($attempt = 0; $attempt -lt 6; $attempt++) {
        $r = Login $guest $email 'WrongPassword!2026'
    }
    Check ((Read-Body $r) -match 'Too many unsuccessful attempts') 'Repeated incorrect logins are throttled'
    Write-Output "All $script:checks authentication checks passed."
}
finally {
    $guest.Dispose(); $admin.Dispose(); $student.Dispose(); $registration.Dispose()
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
