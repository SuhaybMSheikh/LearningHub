param([string]$BaseUrl = 'http://localhost:5080')
$ErrorActionPreference = 'Stop'
# Run against the seeded database or the explicitly enabled sample preview.
function Assert-True([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
}
function Get-Page([string]$Path) {
    $response = Invoke-WebRequest -Uri ($BaseUrl.TrimEnd('/') + $Path) -UseBasicParsing -TimeoutSec 30
    Assert-True ($response.StatusCode -eq 200) "Expected HTTP 200 for $Path"
    Assert-True ($response.Content -notmatch 'Sample lesson draft:') "Private Content leaked on $Path"
    return $response.Content
}
function Get-LessonTitles([string]$Html) {
    return @([regex]::Matches($Html, '<h3>([^<]+)</h3>') |
        ForEach-Object { [System.Net.WebUtility]::HtmlDecode($_.Groups[1].Value) } |
        Where-Object { $_ -ne 'No lessons found' })
}
$cases = @(
    @{ Path='/'; Titles=@('Building a balanced plate','Plan a week of meals','Shopping on a budget') },
    @{ Path='/Lessons'; Titles=@('Breakfast for busy mornings','Building a balanced plate','Make the most of your ingredients','Plan a week of meals','Reading food labels','Shopping on a budget') },
    @{ Path='/Lessons?search=balanced'; Titles=@('Building a balanced plate') },
    @{ Path='/Lessons?category=Nutrition%20Basics'; Titles=@('Building a balanced plate','Reading food labels') },
    @{ Path='/Lessons?search=balanced&category=Nutrition%20Basics'; Titles=@('Building a balanced plate') },
    @{ Path='/Lessons?search=balanced&category=Meal%20Planning'; Titles=@() },
    @{ Path='/Lessons?search=zzzznomatch'; Titles=@() },
    @{ Path='/Lessons?category=UnknownCategory'; Titles=@() },
    @{ Path='/Lessons?search=%20balanced%20'; Titles=@('Building a balanced plate') }
)
foreach ($case in $cases) {
    $html = Get-Page $case.Path
    if ($case.Path -eq '/' -and $html.Contains('Visual preview')) {
        Write-Output 'NOTE: Checking sample preview only; SQL Server execution is not being tested.'
    }
    $actual = @(Get-LessonTitles $html)
    Assert-True (($actual -join '|') -eq ($case.Titles -join '|')) "Unexpected lesson titles for $($case.Path): $actual"
    if ($actual.Count -eq 0) {
        Assert-True ($html.Contains('No lessons found')) "Missing empty-results message"
    } else {
        $guestMessages = [regex]::Matches($html, 'Login to view full lesson\.').Count
        Assert-True ($guestMessages -eq $actual.Count) "Missing guest message"
    }
    Write-Output "PASS $($case.Path)"
}
$filtered = Get-Page '/Lessons?search=balanced&category=Nutrition%20Basics'
Assert-True ($filtered -match 'name="search"[^>]*value="balanced"') 'Search value was lost'
Assert-True ($filtered -match '<option value="Nutrition Basics" selected(?:="selected")?>') 'Category selection was lost'
Assert-True ($filtered -match 'href="/Lessons">Clear filters</a>') 'Missing clear-filters link'
Assert-True ([regex]::Matches($filtered, 'rel="stylesheet"').Count -eq 1) 'Expected one stylesheet'
$about = Get-Page '/Home/About'
foreach ($section in @('Mission','Objectives','Target audience','Project scope')) {
    Assert-True ($about.Contains($section)) "Missing About section: $section"
}
Write-Output 'PASS preserved filters, guest messages, public content boundary, shared stylesheet, and About sections.'

