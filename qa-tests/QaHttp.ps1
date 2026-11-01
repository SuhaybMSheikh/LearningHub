# QA helper for driving ASP.NET Web Forms pages over HTTP (Windows PowerShell 5.1).
# Created by the QA audit; safe to delete. Dot-source it:  . .\qa-tests\QaHttp.ps1
# Redirects are NOT followed automatically so tests can assert on the Location header.

Add-Type -AssemblyName System.Net.Http
if (-not $global:QaBase) { $global:QaBase = 'http://localhost:5088' }

function New-QaSession {
    $handler = New-Object System.Net.Http.HttpClientHandler
    $handler.AllowAutoRedirect = $false
    $handler.UseCookies = $true
    $handler.CookieContainer = New-Object System.Net.CookieContainer
    $client = New-Object System.Net.Http.HttpClient($handler)
    $client.Timeout = [TimeSpan]::FromSeconds(120)
    [pscustomobject]@{ Client = $client; Cookies = $handler.CookieContainer; LastHtml = '' }
}

function ConvertTo-QaResult($response) {
    $body = $response.Content.ReadAsStringAsync().Result
    $loc = $null
    if ($response.Headers.Location) { $loc = $response.Headers.Location.ToString() }
    [pscustomobject]@{
        Status   = [int]$response.StatusCode
        Location = $loc
        Html     = $body
        Headers  = $response.Headers
    }
}

function Get-QaUrl([string]$path) { if ($path -match '^https?://') { $path } else { $global:QaBase + $path } }

# GET a page. -Follow follows up to 5 redirects and reports the chain.
function Invoke-QaGet($s, [string]$path, [switch]$Follow) {
    $url = Get-QaUrl $path
    $chain = @()
    for ($i = 0; $i -lt 6; $i++) {
        $r = ConvertTo-QaResult ($s.Client.GetAsync($url).Result)
        if (-not $Follow -or -not $r.Location -or $r.Status -lt 300 -or $r.Status -ge 400) {
            $r | Add-Member -NotePropertyName Chain -NotePropertyValue $chain -Force
            $r | Add-Member -NotePropertyName FinalUrl -NotePropertyValue $url -Force
            $s.LastHtml = $r.Html
            return $r
        }
        $chain += "$($r.Status)->$($r.Location)"
        $url = (New-Object System.Uri((New-Object System.Uri($url)), $r.Location)).ToString()
    }
}

function Get-QaHiddenFields([string]$html) {
    $fields = [ordered]@{}
    foreach ($m in [regex]::Matches($html, '<input[^>]*type="hidden"[^>]*>')) {
        $tag = $m.Value
        $n = [regex]::Match($tag, 'name="([^"]*)"').Groups[1].Value
        $v = [regex]::Match($tag, 'value="([^"]*)"').Groups[1].Value
        if ($n) { $fields[$n] = [System.Net.WebUtility]::HtmlDecode($v) }
    }
    $fields
}

# Resolve a short control ID (e.g. txtEmail) to its full form name (ctl00$MainContent$txtEmail).
function Resolve-QaName([string]$html, [string]$short) {
    if ($short -match '\$' -or $short -like '__*') { return $short }
    $m = [regex]::Match($html, 'name="([^"]*\$' + [regex]::Escape($short) + ')"')
    if ($m.Success) { return $m.Groups[1].Value }
    return $short
}

# POST back a form. $fields: hashtable of short or full names -> values.
# $button: short ID of the submit button (sent as name=value), or $null.
# -EventTarget: for LinkButton / __doPostBack style posts.
function Invoke-QaPostBack($s, [string]$path, [hashtable]$fields, [string]$button, [string]$EventTarget, [string]$EventArgument = '', [string]$Html) {
    $url = Get-QaUrl $path
    if (-not $Html) { $page = Invoke-QaGet $s $path; $Html = $page.Html }
    $form = Get-QaHiddenFields $Html
    if ($EventTarget) { $form['__EVENTTARGET'] = $EventTarget; $form['__EVENTARGUMENT'] = $EventArgument }
    if ($fields) { foreach ($k in $fields.Keys) { $form[(Resolve-QaName $Html $k)] = [string]$fields[$k] } }
    if ($button) {
        $bn = Resolve-QaName $Html $button
        $bv = [regex]::Match($Html, 'name="' + [regex]::Escape($bn) + '"[^>]*value="([^"]*)"').Groups[1].Value
        if (-not $bv) { $bv = [regex]::Match($Html, 'value="([^"]*)"[^>]*name="' + [regex]::Escape($bn) + '"').Groups[1].Value }
        $form[$bn] = [System.Net.WebUtility]::HtmlDecode($bv)
    }
    $pairs = New-Object 'System.Collections.Generic.List[System.Collections.Generic.KeyValuePair[string,string]]'
    foreach ($k in $form.Keys) { $pairs.Add((New-Object 'System.Collections.Generic.KeyValuePair[string,string]' $k, ([string]$form[$k]))) }
    $content = New-Object System.Net.Http.FormUrlEncodedContent -ArgumentList (,$pairs)
    $r = ConvertTo-QaResult ($s.Client.PostAsync($url, $content).Result)
    $s.LastHtml = $r.Html
    $r
}

function Invoke-QaLogin($s, [string]$email, [string]$password) {
    Invoke-QaPostBack $s '/Account/Login.aspx' @{ txtEmail = $email; txtPassword = $password } 'btnLogin'
}

# Extract visible text of elements by id (labels/validators) for assertions.
function Get-QaText([string]$html, [string]$id) {
    $m = [regex]::Match($html, 'id="[^"]*' + [regex]::Escape($id) + '"[^>]*>(.*?)</', 'Singleline')
    if ($m.Success) { ([regex]::Replace($m.Groups[1].Value, '<[^>]+>', '')).Trim() } else { $null }
}

function Test-QaYsod([string]$html) { $html -match 'Server Error in ''/'' Application|Stack Trace:|Exception Details:' }

# ---- Results recorder -------------------------------------------------------
$global:QaResultsFile = Join-Path $PSScriptRoot 'results\phase2-results.csv'
function Add-QaResult([string]$Id, [string]$Page, [string]$Scenario, [string]$TestInput, [string]$Expected, [string]$Actual, [string]$Status, [string]$Method = 'EXECUTED') {
    $dir = Split-Path $global:QaResultsFile
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
    $row = [pscustomobject]@{ ID = $Id; Page = $Page; Scenario = $Scenario; Input = $TestInput; Expected = $Expected; Actual = $Actual; Status = $Status; Method = $Method; Time = (Get-Date -Format 's') }
    # Replace an earlier row with the same ID so re-runs stay idempotent.
    $existing = @(); if (Test-Path $global:QaResultsFile) { $existing = @(Import-Csv $global:QaResultsFile | Where-Object { $_.ID -ne $Id }) }
    @($existing + $row) | Export-Csv $global:QaResultsFile -NoTypeInformation -Encoding UTF8
    "{0,-8} {1,-5} {2}" -f $Id, $Status, $Actual
}

function Invoke-QaSql([string]$query) {
    sqlcmd -S "(localdb)\MSSQLLocalDB" -E -I -d WAPP_G4 -W -h -1 -s "|" -Q ("SET NOCOUNT ON; " + $query)
}

function Get-QaVisibleText([string]$html) {
    $t = [regex]::Replace($html, '<script.*?</script>|<style.*?</style>', '', 'Singleline')
    $t = [regex]::Replace($t, '<[^>]+>', ' ')
    [System.Net.WebUtility]::HtmlDecode(([regex]::Replace($t, '\s+', ' ')).Trim())
}

# Latest verification code for an address from the pickup folder (QA instance only).
function Get-QaVerificationCode([string]$email) {
    $dir = "$env:TEMP\qa\mail"
    $files = Get-ChildItem $dir -Filter *.eml -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending
    foreach ($f in $files) {
        $c = Get-Content $f.FullName -Raw
        if ($c -match ('(?im)^To:.*' + [regex]::Escape($email))) {
            $m = [regex]::Match($c, '(?im)^X-LearningHub-Verification-Code:\s*(\d{6})')
            if ($m.Success) { return $m.Groups[1].Value }
        }
    }
}

# ---- Fix verification recorder (before/after) -------------------------------
$global:QaFixFile = Join-Path $PSScriptRoot 'results\fix-verification.csv'
function Add-QaFix([string]$Bug, [string]$Test, [string]$Before, [string]$After, [string]$Status) {
    $existing = @(); if (Test-Path $global:QaFixFile) { $existing = @(Import-Csv $global:QaFixFile | Where-Object { -not ($_.Bug -eq $Bug -and $_.Test -eq $Test) }) }
    $row = [pscustomobject]@{ Bug = $Bug; Test = $Test; Before = $Before; After = $After; Status = $Status; Time = (Get-Date -Format 's') }
    @($existing + $row) | Export-Csv $global:QaFixFile -NoTypeInformation -Encoding UTF8
    "{0,-7} {1,-10} {2,-5} {3}" -f $Bug, $Test, $Status, $After
}
function Invoke-QaBuild {
    $root = Split-Path $PSScriptRoot
    $out = & 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\aspnet_compiler.exe' -v /LearningHubQA -p $root -errorstack -nologo 2>&1
    "BUILD exit=$LASTEXITCODE $(($out | Out-String).Trim())"
}