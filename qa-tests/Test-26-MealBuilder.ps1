# Phase 2.5 — Meal Builder (Student2 = QA_TEST_ account). Saved plans are named QA_TEST_*.
. (Join-Path $PSScriptRoot 'QaHttp.ps1')
$P = '/Students/MealBuilder.aspx'
$S = New-QaSession; $null = Invoke-QaLogin $S 'qa_test_student2@example.com' 'QaTest!2026pw'

function AddTarget([string]$html, [int]$foodId) {
    $i = $html.IndexOf("data-food-id=`"$foodId`""); if ($i -lt 0) { return $null }
    $a = [regex]::Match($html.Substring($i), '<a id="MainContent_rptSections_rptFoods_(\d+)_btnAddIngredient_(\d+)"')
    'ctl00$MainContent$rptSections$ctl{0:D2}$rptFoods$ctl{1:D2}$btnAddIngredient' -f [int]$a.Groups[1].Value, [int]$a.Groups[2].Value
}
function PlateTarget([string]$html, [string]$foodName, [string]$cmd) {
    foreach ($m in [regex]::Matches($html, '<article class=''bowl-ingredient-row.*?</article>', 'Singleline')) {
        if ($m.Value.Contains("<strong>$([System.Net.WebUtility]::HtmlEncode($foodName))</strong>")) {
            $id = @{ increase = 'btnIncrease'; decrease = 'btnDecrease'; remove = 'btnRemove' }[$cmd]
            $t = [regex]::Match($m.Value, "id=""MainContent_rptPlate_${id}_(\d+)""").Groups[1].Value
            return ('ctl00$MainContent$rptPlate$ctl{0:D2}${1}' -f [int]$t, $id)
        }
    }
}
function Click([string]$target) { Invoke-QaPostBack $S $P @{} $null -EventTarget $target -Html $S.LastHtml }
function Totals([string]$html) {
    [pscustomobject]@{
        Cal = Get-QaText $html 'lblCalories'; Pro = Get-QaText $html 'lblProtein'; Carb = Get-QaText $html 'lblCarbs'; Fat = Get-QaText $html 'lblFat'
        Items = Get-QaText $html 'lblIngredientCount'; Servings = Get-QaText $html 'lblServingCount'; Msg = Get-QaText $html 'lblMessage'
        Img = [regex]::Match($html, 'id="MainContent_imgBowl"[^>]*src="([^"]+)"').Groups[1].Value
        ProBar = [regex]::Match($html, 'id="MainContent_barProtein"[^>]*style="width:([^;"]+)').Groups[1].Value
        FatBar = [regex]::Match($html, 'id="MainContent_barFat"[^>]*style="width:([^;"]+)').Groups[1].Value
        FatPct = Get-QaText $html 'lblFatPercent'; DV = Get-QaText $html 'lblDailyValues'
        Plate = ([regex]::Matches($html, "<article class='bowl-ingredient-row.*?<strong>(.*?)</strong>.*?serving-stepper.*?<span>([\d.]+)</span>", 'Singleline') | ForEach-Object { "$($_.Groups[1].Value) x$($_.Groups[2].Value)" }) -join '; '
    }
}
$food = @{}; foreach ($row in (Invoke-QaSql "SELECT CAST(FoodItemID AS varchar)+'|'+FoodName+'|'+CAST(Calories AS varchar)+'|'+CAST(ProteinGrams AS varchar)+'|'+CAST(CarbsGrams AS varchar)+'|'+CAST(FatGrams AS varchar) FROM FoodItems")) { $f = $row -split '\|'; $food[$f[1]] = $f }

# MB01 empty state
$r = Invoke-QaGet $S $P; $t = Totals $r.Html
Add-QaResult 'MB01' $P 'Empty plate (new session)' 'GET' '0 totals, 0% bars, cutting board, no errors' "cal=$($t.Cal) items=$($t.Items) servings=$($t.Servings) img=$($t.Img) proteinBar=$($t.ProBar) dv='$($t.DV)'" $(if ($t.Cal -eq '0' -and $t.Items -eq '0 ingredients' -and $t.Img -like '*cutting-board*' -and $t.ProBar -eq '0%') {'PASS'} else {'FAIL'})

# MB02 tamper: post the disabled "Add" of a main ingredient before choosing a base
$locked = AddTarget $r.Html 24
$x = Click $locked; $t = Totals $x.Html
Add-QaResult 'MB02' $P 'Add main ingredient before a base (disabled button posted directly)' "__EVENTTARGET=$locked" 'Rejected server-side, plate unchanged' "HTTP $($x.Status); msg='$($t.Msg)'; plate='$($t.Plate)'; YSOD=$(Test-QaYsod $x.Html)" $(if ($t.Plate -eq '' -and -not (Test-QaYsod $x.Html)) {'PASS'} else {'FAIL'})
if ($x.Status -ne 200) { $r = Invoke-QaGet $S $P }

# MB03 add base, MB04 same food twice merges, add avocado
$x = Click (AddTarget $S.LastHtml 19); $t = Totals $x.Html
Add-QaResult 'MB03' $P 'Add a base (White rice)' 'click Use as base' 'Base on plate, plate image, main section unlocked' "msg='$($t.Msg)'; plate='$($t.Plate)'; img=$($t.Img)" $(if ($t.Plate -eq 'White rice, cooked x1' -and $t.Img -like '*plate-light*') {'PASS'} else {'FAIL'})
$x = Click (AddTarget $S.LastHtml 24); $x = Click (AddTarget $S.LastHtml 24); $t = Totals $x.Html
Add-QaResult 'MB04' $P 'Add the same food twice' 'Chicken breast x2 clicks' 'Merged into one row with 2 servings' "msg='$($t.Msg)'; plate='$($t.Plate)'; items=$($t.Items)" $(if ($t.Plate -eq 'White rice, cooked x1; Chicken breast, roasted x2' -and $t.Items -eq '2 ingredients') {'PASS'} else {'FAIL'})
$x = Click (AddTarget $S.LastHtml 38); $t = Totals $x.Html

# MB05 verify totals by hand: rice x1 + chicken x2 + avocado x1
$exp = @{ Cal = 130 + 2 * 165 + 160; Pro = 2.69 + 2 * 31.02 + 2.00; Carb = 28.17 + 0 + 8.53; Fat = 0.28 + 2 * 3.57 + 14.66 }
$fmt = { param($v) ([decimal]$v).ToString('0.##', [Globalization.CultureInfo]::InvariantCulture) }
$expS = "cal=$(& $fmt $exp.Cal) pro=$(& $fmt $exp.Pro) carb=$(& $fmt $exp.Carb) fat=$(& $fmt $exp.Fat)"
$actS = "cal=$($t.Cal) pro=$($t.Pro) carb=$($t.Carb) fat=$($t.Fat)"
$expDV = "{0}% calories, {1}% protein, {2}% carbs, and {3}% fat." -f [math]::Round($exp.Cal * 100 / 2000, [MidpointRounding]::ToEven), [math]::Round($exp.Pro * 100 / 50), [math]::Round($exp.Carb * 100 / 275), [math]::Round($exp.Fat * 100 / 78)
Add-QaResult 'MB05' $P 'Totals verified by hand (3 foods)' 'Rice 1 (130/2.69/28.17/0.28) + Chicken 2 (165/31.02/0/3.57) + Avocado 1 (160/2/8.53/14.66)' "$expS; DV '$expDV'; protein bar 100% (cap)" "$actS; DV '$($t.DV)'; proteinBar=$($t.ProBar); items=$($t.Items); servings=$($t.Servings)" $(if ($expS -eq $actS -and $t.DV -eq $expDV -and $t.ProBar -eq '100%') {'PASS'} else {'FAIL'})

# MB06 increase / decrease / remove
$x = Click (PlateTarget $S.LastHtml 'Avocado, raw' 'increase'); $a1 = (Totals $x.Html).Plate
$x = Click (PlateTarget $S.LastHtml 'Chicken breast, roasted' 'decrease'); $a2 = (Totals $x.Html).Plate
$x = Click (PlateTarget $S.LastHtml 'Avocado, raw' 'remove'); $t = Totals $x.Html
Add-QaResult 'MB06' $P 'Increase, decrease, remove' 'avocado +1, chicken -1, remove avocado' 'Plate updates each time; totals follow' "after +: '$a1' | after -: '$a2' | after remove: '$($t.Plate)' cal=$($t.Cal)" $(if ($a1 -like '*Avocado, raw x2*' -and $a2 -like '*Chicken breast, roasted x1*' -and $t.Plate -eq 'White rice, cooked x1; Chicken breast, roasted x1' -and $t.Cal -eq '295') {'PASS'} else {'FAIL'})

# MB07 decrease to zero removes the row (no 0 / negative servings)
$x = Click (PlateTarget $S.LastHtml 'Chicken breast, roasted' 'decrease'); $t = Totals $x.Html
Add-QaResult 'MB07' $P 'Decrease a 1-serving item' 'chicken x1 -> minus' 'Row removed (never 0 or negative servings)' "plate='$($t.Plate)' msg='$($t.Msg)'" $(if ($t.Plate -eq 'White rice, cooked x1') {'PASS'} else {'FAIL'})

# MB08 swap base -> bowl image; MB09 servings cap at 100 with huge totals (bar overflow)
$x = Click (AddTarget $S.LastHtml 17); $t = Totals $x.Html
Add-QaResult 'MB08' $P 'Swap base (rice -> oatmeal)' 'click Swap to this base' 'Old base removed, bowl image' "plate='$($t.Plate)' img=$($t.Img) msg='$($t.Msg)'" $(if ($t.Plate -eq 'Oatmeal, cooked with water x1' -and $t.Img -like '*bowl-light*') {'PASS'} else {'FAIL'})
$x = Click (AddTarget $S.LastHtml 35)
for ($i = 0; $i -lt 100; $i++) { $tg = PlateTarget $S.LastHtml 'Olive oil' 'increase'; $x = Click $tg }
$t = Totals $x.Html
Add-QaResult 'MB09' $P 'Servings upper bound + very large totals' '101 clicks on + for olive oil (884 kcal/100 g fat)' 'Capped at 100 servings with message; bars capped at 100%; no overflow/NaN' "plate='$($t.Plate)' msg='$($t.Msg)' cal=$($t.Cal) fat=$($t.Fat) fatBar=$($t.FatBar) fatPct=$($t.FatPct)" $(if ($t.Plate -like '*Olive oil x100*' -and $t.Msg -match '100 servings' -and $t.FatBar -eq '100%') {'PASS'} else {'FAIL'})
$x = Click (PlateTarget $S.LastHtml 'Olive oil' 'remove')
Add-QaResult 'MB10' $P 'Servings typed by user (0, -1, 0.5, abc, 1e10)' 'n/a' 'Validated' 'No free-text servings input exists: servings change only via +/- buttons, held server-side in Session (whole numbers 1-100). Fractional servings (0.5) cannot be expressed.' 'N/A' 'EXECUTED'

# MB11..MB14 save validation
$tries = @(@('MB11', '', 'Empty name'), @('MB12', 'QA', '2-char name'), @('MB13', ('QA_TEST_' + ('x' * 150)), '158-char name (scripted, over MaxLength)'), @('MB14', 'QA_TEST_<b>plan</b>', 'HTML in name'))
foreach ($c in $tries) {
    $before = [int](Invoke-QaSql 'SELECT COUNT(*) FROM MealPlans')
    $x = Invoke-QaPostBack $S $P @{ txtPlanName = $c[1] } 'btnSave' -Html $S.LastHtml
    $after = [int](Invoke-QaSql 'SELECT COUNT(*) FROM MealPlans')
    Add-QaResult $c[0] $P "Save plan: $($c[2])" "'$(if ($c[1].Length -gt 30) { $c[1].Substring(0,20) + '…' } else { $c[1] })'" 'Friendly message, nothing saved' "HTTP $($x.Status); msg='$(Get-QaText $x.Html 'lblMessage')'; plans $before->$after; YSOD=$(Test-QaYsod $x.Html)" $(if ($x.Status -eq 200 -and $before -eq $after -and -not (Test-QaYsod $x.Html)) {'PASS'} else {'FAIL'})
    if ($x.Status -ne 200) { $null = Invoke-QaGet $S $P }
}

# MB15 valid save with apostrophe/unicode/SQL text, then verify DB rows and detail totals
$x = Click (AddTarget $S.LastHtml 24)
$name = "QA_TEST_ O'Brien's plan Zo" + [char]0x00EB + " '; DROP TABLE MealPlans;--"
$before = [int](Invoke-QaSql 'SELECT COUNT(*) FROM MealPlans')
$x = Invoke-QaPostBack $S $P @{ txtPlanName = $name } 'btnSave' -Html $S.LastHtml
$planId = ($x.Location -split 'MealPlanID=')[1]
$items = Invoke-QaSql "SELECT f.FoodName+' x'+CAST(CAST(i.Servings AS decimal(8,0)) AS varchar) FROM MealPlanItems i JOIN FoodItems f ON f.FoodItemID=i.FoodItemID WHERE i.MealPlanID=$planId ORDER BY f.FoodName"
$detail = Invoke-QaGet $S $x.Location
$dCal = Get-QaText $detail.Html 'lblCalories'
$nameMatch = Invoke-QaSql "SELECT CASE WHEN PlanName = N'QA_TEST_ O''Brien''s plan Zo' + NCHAR(235) + N' ''; DROP TABLE MealPlans;--' THEN 'EXACT' ELSE PlanName END FROM MealPlans WHERE MealPlanID=$planId"
Add-QaResult 'MB15' $P 'Save valid plan (apostrophes, unicode, SQL text in name)' $name 'Saved once; PRG redirect to detail; detail totals = builder totals (71+165=236)' "302 -> $($x.Location); plans $before->$(Invoke-QaSql 'SELECT COUNT(*) FROM MealPlans'); name=$nameMatch; items=[$($items -join ', ')]; detail kcal=$dCal; encoded on page=$($detail.Html.Contains('O&#39;Brien&#39;s'))" $(if ($x.Status -eq 302 -and $nameMatch -eq 'EXACT' -and $dCal -eq '236') {'PASS'} else {'FAIL'})

# MB16 refresh/replay the save POST after success (browser resubmit)
$before = [int](Invoke-QaSql 'SELECT COUNT(*) FROM MealPlans')
$replay = Invoke-QaPostBack $S $P @{ txtPlanName = $name } 'btnSave' -Html $S.LastHtml
$r2 = Invoke-QaGet $S $P
$replay = Invoke-QaPostBack $S $P @{ txtPlanName = $name } 'btnSave' -Html $r2.Html
$after = [int](Invoke-QaSql 'SELECT COUNT(*) FROM MealPlans')
Add-QaResult 'MB16' $P 'Re-submit Save after a successful save (refresh / back+resubmit)' 'same POST again' 'No duplicate plan' "plans $before->$after; msg='$(Get-QaText $replay.Html 'lblMessage')'" $(if ($before -eq $after) {'PASS'} else {'FAIL'})

# MB17 double-click Save: two concurrent POSTs with the same form state
$r = Invoke-QaGet $S $P
$x = Click (AddTarget $S.LastHtml 19)
$html = $S.LastHtml; $form = Get-QaHiddenFields $html
$form[(Resolve-QaName $html 'txtPlanName')] = 'QA_TEST_ double click'
$form[(Resolve-QaName $html 'btnSave')] = 'Save meal plan'
$pairs = New-Object 'System.Collections.Generic.List[System.Collections.Generic.KeyValuePair[string,string]]'
foreach ($k in $form.Keys) { $pairs.Add((New-Object 'System.Collections.Generic.KeyValuePair[string,string]' $k, ([string]$form[$k]))) }
$before = [int](Invoke-QaSql 'SELECT COUNT(*) FROM MealPlans')
$t1 = $S.Client.PostAsync("$QaBase$P", (New-Object System.Net.Http.FormUrlEncodedContent -ArgumentList (,$pairs)))
$t2 = $S.Client.PostAsync("$QaBase$P", (New-Object System.Net.Http.FormUrlEncodedContent -ArgumentList (,$pairs)))
$codes = "$([int]$t1.Result.StatusCode)/$([int]$t2.Result.StatusCode)"
$after = [int](Invoke-QaSql 'SELECT COUNT(*) FROM MealPlans')
Add-QaResult 'MB17' $P 'Double-click Save (2 simultaneous POSTs)' 'same form posted twice concurrently' 'Exactly one plan saved' "responses $codes; plans $before->$after" $(if ($after -eq $before + 1) {'PASS'} else {'FAIL'})

# MB18 save without a base (plate has only removed items)
$r = Invoke-QaGet $S $P
$before = [int](Invoke-QaSql 'SELECT COUNT(*) FROM MealPlans')
$x = Invoke-QaPostBack $S $P @{ txtPlanName = 'QA_TEST_ empty plate' } 'btnSave' -Html $r.Html
Add-QaResult 'MB18' $P 'Save an empty plate' 'name ok, no foods' 'Rejected with message' "msg='$(Get-QaText $x.Html 'lblMessage')'; plans $before->$(Invoke-QaSql 'SELECT COUNT(*) FROM MealPlans')" $(if ((Get-QaText $x.Html 'lblMessage') -match 'base' -and $before -eq [int](Invoke-QaSql 'SELECT COUNT(*) FROM MealPlans')) {'PASS'} else {'FAIL'})

# MB19 duplicate plan name allowed?
Add-QaResult 'MB19' $P 'Duplicate plan name' 'second save with an existing name' 'Defined behaviour' 'Allowed by design (no uniqueness check in code or schema); MB17 + MB15 show distinct names, code path identical' 'INFO' 'STATIC'
"PLAN_ID=$planId"
