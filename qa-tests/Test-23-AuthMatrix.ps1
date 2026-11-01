# Phase 2.3 — Authorisation matrix: every .aspx page as Guest / Student / Student2 / Admin (QA instance).
. (Join-Path $PSScriptRoot 'QaHttp.ps1')
$root = Split-Path $PSScriptRoot
$pages = Get-ChildItem $root -Recurse -Filter *.aspx | Where-Object { $_.FullName -notmatch '\\qa-tests\\' } |
    ForEach-Object { '/' + $_.FullName.Substring($root.Length + 1).Replace('\', '/') } | Sort-Object
$pages += '/LessonMedia.ashx?id=1'

$sess = [ordered]@{ G = New-QaSession; S = New-QaSession; S2 = New-QaSession; A = New-QaSession }
$null = Invoke-QaLogin $sess.S 'tp078889@mail.apu.edu.my' 'Tp078889@2410'
$null = Invoke-QaLogin $sess.S2 'qa_test_student2@example.com' 'QaTest!2026pw'
$null = Invoke-QaLogin $sess.A 'admin@learninghub.local' 'AdminTest!2026'

function Expect([string]$p, [string]$role) {
    $login = '302 /Account/Login.aspx'
    if ($p -like '/Public/*') { return '200' }
    if ($p -like '/LessonMedia.ashx*') { if ($role -eq 'G') { return '401' } else { return '404' } }
    if ($p -eq '/Account/Logout.aspx') { return $login }
    if ($p -in '/Account/Login.aspx', '/Account/Register.aspx', '/Account/VerifyEmail.aspx') {
        if ($role -eq 'G') { return '200' } elseif ($role -eq 'A') { return '302 /Admin/Dashboard.aspx' } else { return '302 /Students/Dashboard.aspx' } }
    if ($p -eq '/Account/Profile.aspx') { if ($role -eq 'G') { return $login } else { return '200' } }
    if ($p -eq '/Account/MyEnrollments.aspx') { if ($role -eq 'G') { return $login } else { return '302 /Students/Dashboard.aspx#lessons' } }
    if ($p -like '/Students/*') {
        if ($role -eq 'G') { return $login }; if ($role -eq 'A') { return '302 /Admin/Dashboard.aspx' }
        if ($p -like '*/Assessment.aspx') { return '302 /Students/Quiz.aspx' }
        if ($p -like '*/AssessmentResult.aspx') { return '302 /Students/QuizResult.aspx' }
        return '200' }
    if ($p -like '/Admin/*') {
        if ($role -eq 'G') { return $login }; if ($role -in 'S', 'S2') { return '302 /Students/Dashboard.aspx' }
        if ($p -like '*/ManageQuizzes.aspx') { return '302 /Admin/ManageResources.aspx' }
        return '200' }
    return '?'
}

$matrix = @()
foreach ($p in $pages) {
    if ($p -eq '/Account/Logout.aspx') { continue }   # tested separately so it does not end the matrix sessions
    $cells = [ordered]@{ Page = $p }
    $allOk = $true
    foreach ($role in $sess.Keys) {
        $r = Invoke-QaGet $sess[$role] $p
        $actual = if ($r.Location) { "$($r.Status) $($r.Location)" } else { "$($r.Status)" }
        if (Test-QaYsod $r.Html) { $actual += ' YSOD' }
        $exp = Expect $p $role
        $ok = $actual -eq $exp
        if (-not $ok) { $allOk = $false }
        $cells["${role}_Expected"] = $exp; $cells["${role}_Actual"] = $actual
    }
    $cells['Status'] = if ($allOk) { 'PASS' } else { 'FAIL' }
    $matrix += [pscustomobject]$cells
}
# Logout for each role using throwaway sessions
foreach ($role in 'G', 'S', 'A') {
    $t = New-QaSession
    if ($role -eq 'S') { $null = Invoke-QaLogin $t 'qa_test_student2@example.com' 'QaTest!2026pw' }
    if ($role -eq 'A') { $null = Invoke-QaLogin $t 'admin@learninghub.local' 'AdminTest!2026' }
    $r = Invoke-QaGet $t '/Account/Logout.aspx'; $after = Invoke-QaGet $t '/Account/Profile.aspx'
    $matrix += [pscustomobject]@{ Page = "/Account/Logout.aspx (as $role)"; G_Expected = '302 /Account/Login.aspx'; G_Actual = "$($r.Status) $($r.Location); then Profile -> $($after.Status) $($after.Location)"; Status = $(if ($r.Location -eq '/Account/Login.aspx' -and $after.Location -eq '/Account/Login.aspx') {'PASS'} else {'FAIL'}) }
}
$out = Join-Path $PSScriptRoot 'results\auth-matrix.csv'
$matrix | Export-Csv $out -NoTypeInformation -Encoding UTF8
$matrix | ForEach-Object { "{0,-5} {1,-38} G={2,-28} S={3,-28} S2={4,-28} A={5}" -f $_.Status, $_.Page, $_.G_Actual, $_.S_Actual, $_.S2_Actual, $_.A_Actual }

# URL variations against Admin pages as Guest and Student
$variants = '/admin/dashboard.aspx', '/ADMIN/DASHBOARD.ASPX', '/Admin/Dashboard.aspx/', '/Admin/Dashboard.aspx/extra', '/Admin//Dashboard.aspx',
    '/Admin/./Dashboard.aspx', '/Public/../Admin/Dashboard.aspx', '/%41dmin/Dashboard.aspx', '/Admin/Dashboard.aspx%20', '/Admin/Dashboard.aspx.', '/admin/manageusers.aspx?x=1', '/Students/../Admin/ManageUsers.aspx', '/Admin/ManageUsers.aspx;.css'
foreach ($v in $variants) {
    $g = Invoke-QaGet $sess.G $v; $st = Invoke-QaGet $sess.S $v
    $leak = ($g.Status -eq 200 -and $g.Html -match 'Manage|ADMIN DASHBOARD') -or ($st.Status -eq 200 -and $st.Html -match 'Manage Users|ADMIN DASHBOARD')
    Add-QaResult ("AZ-URL" + ([array]::IndexOf($variants, $v) + 1)) $v 'Admin URL variation (case, slash, path info, encoding)' $v 'No admin content for Guest/Student' "Guest=$($g.Status) $($g.Location); Student=$($st.Status) $($st.Location)" $(if ($leak) {'FAIL'} else {'PASS'})
}
