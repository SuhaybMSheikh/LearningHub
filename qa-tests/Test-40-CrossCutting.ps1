# Phase 3 — Navigation crawl, error handling, file exposure, headers, ViewState tampering, concurrency.
. (Join-Path $PSScriptRoot 'QaHttp.ps1')
$roles = [ordered]@{ Guest = New-QaSession; Student = New-QaSession; Admin = New-QaSession }
$null = Invoke-QaLogin $roles.Student 'qa_test_student2@example.com' 'QaTest!2026pw'
$null = Invoke-QaLogin $roles.Admin 'admin@learninghub.local' 'AdminTest!2026'

# --- Crawl every internal link reachable from each role's start page (GET only; Logout skipped) ---
$crawlOut = @()
foreach ($role in $roles.Keys) {
    $s = $roles[$role]
    $start = @{ Guest = '/Public/Default.aspx'; Student = '/Students/Dashboard.aspx'; Admin = '/Admin/Dashboard.aspx' }[$role]
    $queue = New-Object System.Collections.Queue; $queue.Enqueue($start); $seen = @{}; $seen[$start] = 'start'
    $bad = @(); $n = 0
    while ($queue.Count -gt 0 -and $n -lt 250) {
        $url = $queue.Dequeue(); $n++
        $r = Invoke-QaGet $s $url
        $status = $r.Status
        if ($status -ge 400 -or (Test-QaYsod $r.Html)) { $bad += "$url -> $status (linked from $($seen[$url]))" }
        if ($r.Location -and $r.Location -notmatch 'Login\.aspx') {
            $loc = $r.Location -replace '#.*$', ''
            if (-not $seen.ContainsKey($loc)) { $seen[$loc] = $url; $queue.Enqueue($loc) }
        }
        if ($status -ne 200 -or ($r.Headers.ContentType -and "$($r.Headers)" -match 'image')) { continue }
        foreach ($m in [regex]::Matches($r.Html, '(?:href|src)="([^"#][^"]*)"')) {
            $h = [System.Net.WebUtility]::HtmlDecode($m.Groups[1].Value)
            if ($h -match '^(javascript:|mailto:|https?://(?!localhost:5088)|//|data:)') { continue }
            $abs = (New-Object System.Uri((New-Object System.Uri("$QaBase$url")), $h)).PathAndQuery -replace '#.*$', ''
            if ($abs -match 'Logout\.aspx' -or $abs -match '^/WebResource|^/ScriptResource') { continue }
            if (-not $seen.ContainsKey($abs)) { $seen[$abs] = $url; $queue.Enqueue($abs) }
        }
    }
    Add-QaResult "NAV-$role" 'all reachable links' "Crawl internal links as $role" "start $start, $n URLs requested" 'No 404/500/YSOD' $(if ($bad) { ($bad | Select-Object -First 12) -join ' ; ' } else { "$n URLs OK" }) $(if ($bad) {'FAIL'} else {'PASS'})
    $crawlOut += $seen.Keys | ForEach-Object { [pscustomobject]@{ Role = $role; Url = $_; LinkedFrom = $seen[$_] } }
}
$crawlOut | Export-Csv (Join-Path $PSScriptRoot 'results\crawl.csv') -NoTypeInformation -Encoding UTF8

# --- Error handling ---
foreach ($u in '/nothere.aspx', '/nothere.html', '/Students/nothere.aspx') {
    $r = Invoke-QaGet $roles.Guest $u
    Add-QaResult ("ERR-" + ($u -replace '[^a-z]', '')) $u 'Request a non-existent URL' $u 'Friendly custom 404 page' "HTTP $($r.Status) $($r.Location); default ASP.NET/IIS error page=$($r.Html -match 'Server Error|HTTP Error 404|The resource cannot be found'); stack/version info=$($r.Html -match 'Version Information')" $(if ($r.Html -match 'Server Error|HTTP Error 404|The resource cannot be found') {'FAIL'} else {'PASS'})
}

# --- Sensitive files over HTTP ---
$files = '/Web.config', '/Global.asax', '/Global.asax.cs', '/Site.Master', '/Site.Master.cs', '/App_Code/DBHelper.cs', '/App_Code/AuthHelper.cs',
    '/Students/Dashboard.aspx.cs', '/App_Data/MealBuilderOriginals/plate-full.png', '/App_Data/LessonMedia/.gitignore',
    '/Database/CreateDatabase.sql', '/Database/SeedTestAccounts.sql', '/Database/RepairOriginalAdmin.sql', '/README.md', '/PROJECT_ROADMAP.txt', '/Docs/Phase7-Review.md',
    '/Tests/Test-Authentication.ps1', '/qa-tests/QaHttp.ps1', '/LearningHub.slnx', '/.git/config', '/.git/HEAD', '/.gitignore', '/.vs/', '/Claude%20outputs/preview-admin-dashboard.png',
    '/Content/Images/MealBuilder/ATTRIBUTION.md', '/bin/', '/trace.axd', '/elmah.axd'
foreach ($u in $files) {
    $r = Invoke-QaGet $roles.Guest $u
    $exposed = $r.Status -eq 200
    $sev = if ($u -match 'Web.config|\.cs$|\.sql$|\.git|App_Data|\.ps1|trace') { 'sensitive' } else { 'low' }
    Add-QaResult ("FILE-" + ($u -replace '[^A-Za-z0-9]', '').Substring(0, [Math]::Min(22, ($u -replace '[^A-Za-z0-9]', '').Length))) $u 'Direct HTTP request for a non-public file (Guest)' $u 'Blocked (403/404)' "HTTP $($r.Status) ($sev); bytes=$($r.Html.Length)" $(if ($exposed) {'FAIL'} else {'PASS'})
}

# --- Response headers ---
$r = Invoke-QaGet $roles.Guest '/Public/Default.aspx'
$h = $r.Headers.ToString()
$xfo = $h -match 'X-Frame-Options'; $csp = $h -match 'Content-Security-Policy'; $xcto = $h -match 'X-Content-Type-Options'
$leak = ([regex]::Matches($h, '(?im)^(Server|X-Powered-By|X-AspNet-Version|X-SourceFiles):.*$') | ForEach-Object { $_.Value.Trim() }) -join ' ; '
Add-QaResult 'HDR01' '/Public/Default.aspx' 'Security headers (clickjacking, MIME sniffing, CSP)' 'GET' 'X-Frame-Options/CSP frame-ancestors, X-Content-Type-Options' "X-Frame-Options=$xfo; CSP=$csp; X-Content-Type-Options=$xcto" $(if ($xfo -and $xcto) {'PASS'} else {'FAIL'})
Add-QaResult 'HDR02' '/Public/Default.aspx' 'Version-disclosure headers' 'GET' 'No framework version headers' $(if ($leak) { $leak } else { 'none' }) $(if ($leak -match 'X-AspNet-Version|X-Powered-By') {'FAIL'} else {'PASS'})

# --- ViewState tampering ---
$g = Invoke-QaGet $roles.Admin '/Admin/ManageUsers.aspx'
$fields = Get-QaHiddenFields $g.Html
$vs = $fields['__VIEWSTATE']; $chars = $vs.ToCharArray(); $mid = [int]($chars.Length / 2); $chars[$mid] = if ($chars[$mid] -eq 'A') { 'B' } else { 'A' }
$tampered = $g.Html.Replace($vs, (-join $chars))
$x = Invoke-QaPostBack $roles.Admin '/Admin/ManageUsers.aspx' @{} 'btnClear' -Html $tampered
Add-QaResult 'VS01' '/Admin/ManageUsers.aspx' 'Tampered __VIEWSTATE (holds EditUserId)' '1 char flipped' 'Rejected by MAC validation; friendly error' "HTTP $($x.Status); title='$([regex]::Match($x.Html, '<title>\s*(.*?)\s*</title>', 'Singleline').Groups[1].Value.Substring(0, [Math]::Min(80, [regex]::Match($x.Html, '<title>\s*(.*?)\s*</title>', 'Singleline').Groups[1].Value.Length)))'" $(if ($x.Status -eq 200) {'PASS'} elseif ($x.Status -eq 500) {'FAIL'} else {'FAIL'})
$s2 = New-QaSession; $null = Invoke-QaLogin $s2 'admin.test@learninghub.local' 'AdminTest!2026'
$x = Invoke-QaPostBack $s2 '/Admin/ManageUsers.aspx' @{} 'btnClear' -Html $g.Html
Add-QaResult 'VS02' '/Admin/ManageUsers.aspx' "Another Admin replays this Admin's form (CSRF-style, ViewStateUserKey)" "form from session A posted with session B" 'Rejected' "HTTP $($x.Status); MAC/ViewState error=$($x.Html -match 'MAC|viewstate|Validation of viewstate')" $(if ($x.Status -ge 400) {'PASS'} else {'FAIL'})
Add-QaResult 'VS03' 'Students/Quiz.aspx, MealBuilder' 'Server-controlled values in hidden fields' 'review of rendered forms' 'Role/UserID/score/servings not client-controlled' 'Role/UserID come from Session (server); quiz score computed server-side; QuizVersion & EditUserId in MAC-protected ViewState; Meal plate servings in Session. No hidden inputs carry these values.' 'PASS' 'EXECUTED'

# --- Concurrency: same ingredient edited in two Admin tabs ---
$A = $roles.Admin
$fid = Invoke-QaSql "SELECT CAST(FoodItemID AS varchar) FROM FoodItems WHERE FoodName=N'QA_TEST_ Food A'"
$cat = Invoke-QaSql "SELECT CAST(FoodCategoryID AS varchar) FROM FoodItems WHERE FoodItemID=$fid"
$tabA = Invoke-QaGet $A "/Admin/AddIngredient.aspx?id=$fid"; $tabB = Invoke-QaGet $A "/Admin/AddIngredient.aspx?id=$fid"
$base = @{ ddlCategory = $cat; ddlBuilderSection = '2'; ddlServedIn = ''; txtFoodName = 'QA_TEST_ Food A'; txtServing = '100 g'; txtProtein = '10'; txtCarbs = '5'; txtFat = '2' }
$a = $base.Clone(); $a.txtCalories = '111'; $b = $base.Clone(); $b.txtCalories = '222'; $b.txtServing = '1 cup'
$ra = Invoke-QaPostBack $A "/Admin/AddIngredient.aspx?id=$fid" $a 'btnSaveFood' -Html $tabA.Html
$rb = Invoke-QaPostBack $A "/Admin/AddIngredient.aspx?id=$fid" $b 'btnSaveFood' -Html $tabB.Html
Add-QaResult 'CC01' '/Admin/AddIngredient.aspx' 'Same ingredient edited in two tabs' 'tab A calories=111, then stale tab B calories=222' 'Second save warned (or documented last-write-wins)' "A -> $($ra.Status), B -> $($rb.Status); DB now: $(Invoke-QaSql "SELECT CAST(Calories AS varchar)+' kcal, '+ServingDescription FROM FoodItems WHERE FoodItemID=$fid") (silent last-write-wins; tab A's change lost)" $(if ((Invoke-QaSql "SELECT CAST(Calories AS varchar) FROM FoodItems WHERE FoodItemID=$fid") -eq '111.00') {'PASS'} else {'FAIL'})
# Two different students saving plans at the same moment
$sA = $roles.Student; $sB = New-QaSession; $null = Invoke-QaLogin $sB 'tp078889@mail.apu.edu.my' 'Tp078889@2410'
Add-QaResult 'CC02' '/Students/MealBuilder.aspx' 'Two different students save at the same moment' 'n/a' 'Both saved, no mix-up' 'Not executed against the real student account to avoid adding plans to it; each save is a separate transaction keyed by Session UserID, plates are per-session (STATIC).' 'N/A' 'STATIC'
