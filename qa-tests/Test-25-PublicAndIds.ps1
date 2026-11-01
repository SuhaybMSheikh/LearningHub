# Phase 2.4 — Public pages, Browse search edge cases, invalid-ID sweep across every ID-taking page.
. (Join-Path $PSScriptRoot 'QaHttp.ps1')
$G = New-QaSession
$S = New-QaSession; $null = Invoke-QaLogin $S 'tp078889@mail.apu.edu.my' 'Tp078889@2410'
$A = New-QaSession; $null = Invoke-QaLogin $A 'admin@learninghub.local' 'AdminTest!2026'

# Public pages load with real data
foreach ($p in '/Public/Default.aspx', '/Public/Browse.aspx', '/Public/About.aspx') {
    $r = Invoke-QaGet $G $p
    $cards = ([regex]::Matches($r.Html, 'public-lesson-card')).Count
    $title = [regex]::Match($r.Html, '<title>\s*(.*?)\s*</title>', 'Singleline').Groups[1].Value
    Add-QaResult ("PUB-" + ($p -replace '.*/|\.aspx')) $p 'Guest loads page with real data' 'GET' '200, content, no YSOD' "HTTP $($r.Status); lesson cards=$cards; <title>='$title'; YSOD=$(Test-QaYsod $r.Html)" $(if ($r.Status -eq 200 -and -not (Test-QaYsod $r.Html)) {'PASS'} else {'FAIL'})
}

# Browse search edge cases
$lessonCount = [int](Invoke-QaSql 'SELECT COUNT(*) FROM LearningResources')
$searches = [ordered]@{
    'BR01' = @('', 'Empty search', 'all lessons')
    'BR02' = @('%', 'Percent wildcard', '0 results (literal %) — no lesson title contains %')
    'BR03' = @('_', 'Underscore wildcard', '0 results (literal _)')
    'BR04' = @("'", 'Apostrophe', 'no error')
    'BR05' = @('< x', 'Angle bracket (not a tag)', 'no error')
    'BR06' = @('<b>', 'HTML tag', 'friendly handling')
    'BR07' = @(('a' * 100), '100-char search', 'no error, maybe 0 results')
    'BR08' = @(('a' * 150), '150-char search (over MaxLength, scripted)', 'friendly message')
    'BR09' = @('zzqqxxnotfound', 'No results', 'friendly no-results message')
    'BR10' = @(([string][char]0x00E9 + [char]0x674E + [char]0x0645), 'Unicode', 'no error')
    'BR11' = @("' OR 1=1 --", 'SQL injection', 'treated as text, 0 results')
    'BR12' = @('[a-z]', 'LIKE bracket pattern', 'literal match, 0 results')
}
foreach ($k in $searches.Keys) {
    $c = $searches[$k]
    $r = Invoke-QaPostBack (New-QaSession) '/Public/Browse.aspx' @{ txtSearch = $c[0] } 'btnSearch'
    $count = [regex]::Match($r.Html, '(\d+) lesson\(s\) found').Groups[1].Value
    $msg = Get-QaText $r.Html 'lblMessage'
    $empty = $r.Html -match 'No lessons match your search'
    $ok = $r.Status -eq 200 -and -not (Test-QaYsod $r.Html)
    if ($k -in 'BR02', 'BR03', 'BR12') { $ok = $ok -and $count -eq '0' }
    if ($k -eq 'BR09') { $ok = $ok -and $empty }
    if ($k -eq 'BR01') { $ok = $ok -and [int]$count -eq $lessonCount }
    Add-QaResult $k '/Public/Browse.aspx' "Search: $($c[1])" $(if ($c[0].Length -gt 30) { "'$($c[0].Substring(0,10))…' len=$($c[0].Length)" } else { "'$($c[0])'" }) $c[2] "HTTP $($r.Status); count=$count; label='$msg'; empty-panel=$empty; YSOD=$(Test-QaYsod $r.Html)" $(if ($ok) {'PASS'} else {'FAIL'})
}
$r = Invoke-QaPostBack (New-QaSession) '/Public/Browse.aspx' @{ ddlCategory = '999999' } 'btnSearch'
Add-QaResult 'BR13' '/Public/Browse.aspx' 'Tampered category value not in list' 'ddlCategory=999999' 'Friendly handling' "HTTP $($r.Status); YSOD=$(Test-QaYsod $r.Html); first error line='$([regex]::Match($r.Html, '<title>\s*(.*?)\s*</title>', 'Singleline').Groups[1].Value)'" $(if ($r.Status -eq 200 -and -not (Test-QaYsod $r.Html)) {'PASS'} else {'FAIL'})

# Invalid-ID sweep
$validLesson = Invoke-QaSql 'SELECT TOP 1 CAST(ResourceID AS varchar) FROM LearningResources ORDER BY ResourceID'
$validQuiz = Invoke-QaSql 'SELECT TOP 1 CAST(AssessmentID AS varchar) FROM Assessments WHERE IsDeleted=0 ORDER BY AssessmentID'
$validFood = Invoke-QaSql 'SELECT TOP 1 CAST(FoodItemID AS varchar) FROM FoodItems ORDER BY FoodItemID'
$targets = @(
    @('/Public/ResourceDetail.aspx', 'ResourceID', $G, $validLesson),
    @('/Students/LessonViewer.aspx', 'LessonID', $S, $validLesson),
    @('/Students/Quiz.aspx', 'QuizID', $S, $validQuiz),
    @('/Students/QuizResult.aspx', 'SubmissionID', $S, $null),
    @('/Students/MealPlanDetail.aspx', 'MealPlanID', $S, $null),
    @('/Students/PostDetail.aspx', 'PostID', $S, $null),
    @('/Students/Discussion.aspx', 'LessonID', $S, $validLesson),
    @('/Admin/AddLesson.aspx', 'id', $A, $validLesson),
    @('/Admin/AddQuiz.aspx', 'id', $A, $validQuiz),
    @('/Admin/AddQuiz.aspx', 'LessonID', $A, $validLesson),
    @('/Admin/AddIngredient.aspx', 'id', $A, $validFood),
    @('/Admin/DiscussionDetail.aspx', 'id', $A, $null)
)
$values = @('', 'abc', '-1', '0', '99999999999', '2147483647', '999999', "1' OR '1'='1", '1;DROP TABLE Users', '1.5', '%00', '<script>')
$n = 0
foreach ($t in $targets) {
    $fails = @(); $notes = @()
    foreach ($v in $values) {
        $url = "$($t[0])?$($t[1])=$([uri]::EscapeDataString($v))"
        $r = Invoke-QaGet $t[2] $url
        if ($r.Status -ge 500 -or (Test-QaYsod $r.Html)) { $fails += "'$v'->$($r.Status)" }
        else { $notes += "'$v'->$($r.Status)" }
    }
    if ($t[3]) { $ok = Invoke-QaGet $t[2] "$($t[0])?$($t[1])=$($t[3])"; $notes += "valid $($t[3])->$($ok.Status)" }
    $n++
    Add-QaResult "ID$('{0:D2}' -f $n)" $t[0] "Invalid IDs in ?$($t[1])=" ($values -join ' , ') 'Friendly message/redirect, never a stack trace' $(if ($fails) { 'ERRORS: ' + ($fails -join '; ') + ' | ok: ' + ($notes -join ' ') } else { $notes -join ' ' }) $(if ($fails) {'FAIL'} else {'PASS'})
}

# Specific friendly-message checks
$r = Invoke-QaGet $G '/Public/ResourceDetail.aspx?ResourceID=999999'
Add-QaResult 'RD01' '/Public/ResourceDetail.aspx' 'Non-existent lesson' 'ResourceID=999999' "'Lesson not found.'" "msg='$(Get-QaText $r.Html 'lblMessage')'" $(if ($r.Html -match 'Lesson not found') {'PASS'} else {'FAIL'})
$r = Invoke-QaGet $G '/Public/ResourceDetail.aspx'
Add-QaResult 'RD02' '/Public/ResourceDetail.aspx' 'Missing ID' '(none)' 'Friendly prompt' "msg='$(Get-QaText $r.Html 'lblMessage')'" $(if ($r.Html -match 'Choose a lesson') {'PASS'} else {'FAIL'})
$r = Invoke-QaGet $G "/Public/ResourceDetail.aspx?ResourceID=$validLesson"
$full = Invoke-QaSql "SELECT LEN(Description) FROM LearningResources WHERE ResourceID=$validLesson"
$shown = [regex]::Match($r.Html, 'public-detail-copy[^>]*>(.*?)</p>', 'Singleline').Groups[1].Value
Add-QaResult 'RD03' '/Public/ResourceDetail.aspx' 'Guest sees locked preview only' "ResourceID=$validLesson" 'Preview (partial) + sign-in prompt; no Read-full-lesson button' "description len=$full; preview len=$($shown.Length); guest prompt=$($r.Html -match 'Continue your learning'); read button=$($r.Html -match 'Read the full lesson')" $(if ($r.Html -match 'Continue your learning' -and $r.Html -notmatch 'Read the full lesson' -and $shown.Length -lt [int]$full) {'PASS'} else {'FAIL'})
$r = Invoke-QaGet $S "/Public/ResourceDetail.aspx?ResourceID=$validLesson"
Add-QaResult 'RD04' '/Public/ResourceDetail.aspx' 'Student sees Read-full-lesson link' "ResourceID=$validLesson" 'Read button shown, guest prompt hidden' "guest prompt=$($r.Html -match 'Continue your learning'); read button=$($r.Html -match 'Read the full lesson')" $(if ($r.Html -notmatch 'Continue your learning' -and $r.Html -match 'Read the full lesson') {'PASS'} else {'FAIL'})
