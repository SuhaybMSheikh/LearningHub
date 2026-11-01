# Phase 2.6 — Admin food CRUD (AddIngredient / ManageFood). All created foods are named QA_TEST_*.
. (Join-Path $PSScriptRoot 'QaHttp.ps1')
$A = New-QaSession; $null = Invoke-QaLogin $A 'admin@learninghub.local' 'AdminTest!2026'
$S = New-QaSession; $null = Invoke-QaLogin $S 'qa_test_student2@example.com' 'QaTest!2026pw'
$AI = '/Admin/AddIngredient.aspx'; $MF = '/Admin/ManageFood.aspx'
$cat = Invoke-QaSql "SELECT CAST(FoodCategoryID AS varchar) FROM FoodItems WHERE FoodName=N'Chicken breast, roasted'"
function Foods { [int](Invoke-QaSql 'SELECT COUNT(*) FROM FoodItems') }
function SaveFood([string]$path, [hashtable]$f) {
    $g = Invoke-QaGet $A $path
    $d = @{ ddlCategory = $cat; ddlBuilderSection = '2'; ddlServedIn = ''; txtFoodName = 'QA_TEST_ Food'; txtServing = '100 g'; txtCalories = '100'; txtProtein = '10'; txtCarbs = '5'; txtFat = '2'; txtNewCategory = '' }
    foreach ($k in $f.Keys) { $d[$k] = $f[$k] }
    $r = Invoke-QaPostBack $A $path $d 'btnSaveFood' -Html $g.Html
    $msgs = @((Get-QaText $r.Html 'lblFoodMessage')) + @([regex]::Matches($r.Html, '<span[^>]*style="color:Red;"[^>]*>(.*?)</span>') | ForEach-Object { $_.Groups[1].Value })
    $r | Add-Member -NotePropertyName Msg -NotePropertyValue (($msgs | Where-Object { $_ }) -join ' | ') -Force
    $r
}
function Check($id, $scen, $in, $exp, $r, $before, [bool]$shouldInsert) {
    $after = Foods
    $ok = if ($shouldInsert) { $r.Status -eq 302 -and $after -eq $before + 1 } else { $r.Status -eq 200 -and $after -eq $before -and -not (Test-QaYsod $r.Html) }
    Add-QaResult $id $AI $scen $in $exp "HTTP $($r.Status) $($r.Location); msg='$($r.Msg)'; foods $before->$after; YSOD=$(Test-QaYsod $r.Html)" $(if ($ok) {'PASS'} else {'FAIL'})
}

$b = Foods; $r = SaveFood $AI @{ txtFoodName = 'QA_TEST_ Food A'; txtCalories = '100'; txtProtein = '10'; txtCarbs = '5'; txtFat = '2' }
Check 'AF01' 'Insert valid ingredient' 'QA_TEST_ Food A 100/10/5/2' 'Saved, redirect to list' $r $b $true
$b = Foods; $r = SaveFood $AI @{ ddlCategory = ''; txtFoodName = ''; txtServing = ''; txtCalories = ''; txtProtein = ''; txtCarbs = ''; txtFat = '' }
Check 'AF02' 'All fields empty' '(empty)' 'Validation messages, nothing saved' $r $b $false
$b = Foods; $r = SaveFood $AI @{ txtFoodName = '     ' }
Check 'AF03' 'Whitespace-only name' "'     '" 'Rejected' $r $b $false
$b = Foods; $r = SaveFood $AI @{ txtFoodName = ('QA_TEST_' + ('z' * 150)) }
Check 'AF04' 'Name over 150 chars (scripted)' '158 chars' 'Rejected, no SQL truncation' $r $b $false
$i = 0
foreach ($v in '-1', 'abc', '1.555', '99999999', '1e10', '1,5', ' ', '10001') {
    $i++; $b = Foods; $r = SaveFood $AI @{ txtFoodName = "QA_TEST_ Bad number $i"; txtCalories = $v }
    Check "AF05.$i" "Invalid calories value" "calories='$v'" 'Rejected with message' $r $b $false
}
$b = Foods; $r = SaveFood $AI @{ txtFoodName = 'QA_TEST_ Zero Food'; txtCalories = '0'; txtProtein = '0'; txtCarbs = '0'; txtFat = '0' }
Check 'AF06' 'Zero nutrition values' '0/0/0/0' 'Accepted (water etc.)' $r $b $true
$b = Foods; $r = SaveFood $AI @{ txtFoodName = 'QA_TEST_ Decimal Food'; txtCalories = '10000'; txtProtein = '0.5'; txtCarbs = '999.99'; txtFat = '1000' }
Check 'AF07' 'Boundary/decimal values' '10000 / 0.5 / 999.99 / 1000' 'Accepted' $r $b $true
$b = Foods; $r = SaveFood $AI @{ txtFoodName = 'qa_test_ food a' }
Check 'AF08' 'Duplicate name in same category (different case)' 'qa_test_ food a' "'already exists'" $r $b $false
$b = Foods; $r = SaveFood $AI @{ txtFoodName = 'QA_TEST_ <b>bold</b>' }
Check 'AF09' 'HTML in name' 'QA_TEST_ <b>bold</b>' 'Encoded or friendly rejection' $r $b $false
$b = Foods; $r = SaveFood $AI @{ ddlBuilderSection = '1'; ddlServedIn = ''; txtFoodName = 'QA_TEST_ Base no vessel' }
Check 'AF10' 'Base section without Served-in' 'section=1, servedIn empty' 'Rejected' $r $b $false
$b = Foods; $r = SaveFood $AI @{ ddlCategory = '999999'; txtFoodName = 'QA_TEST_ tampered category' }
Check 'AF11' 'Tampered category id' 'ddlCategory=999999' 'Friendly rejection' $r $b $false

# Attribute-injection payload (passes request validation: no '<')
$xss = "QA_TEST_ Hershey's x' onmouseover='alert(document.domain)' data-x='"
$b = Foods; $r = SaveFood $AI @{ txtFoodName = $xss; txtCalories = '50' }
Check 'AF12' "Apostrophes + attribute-injection payload in name" $xss 'Saved as text; must be encoded wherever shown' $r $b $true
$xssId = Invoke-QaSql "SELECT CAST(FoodItemID AS varchar) FROM FoodItems WHERE FoodName LIKE N'QA[_]TEST[_] Hershey%'"
$foodAId = Invoke-QaSql "SELECT CAST(FoodItemID AS varchar) FROM FoodItems WHERE FoodName=N'QA_TEST_ Food A'"

# Put QA foods on Student2's plate: base + QA_TEST_ Food A + payload food
$mb = Invoke-QaGet $S '/Students/MealBuilder.aspx'
function AddT([string]$html, [int]$id) { $i = $html.IndexOf("data-food-id=`"$id`""); $a = [regex]::Match($html.Substring($i), '<a id="MainContent_rptSections_rptFoods_(\d+)_btnAddIngredient_(\d+)"'); 'ctl00$MainContent$rptSections$ctl{0:D2}$rptFoods$ctl{1:D2}$btnAddIngredient' -f [int]$a.Groups[1].Value, [int]$a.Groups[2].Value }
$x = Invoke-QaPostBack $S '/Students/MealBuilder.aspx' @{} $null -EventTarget (AddT $mb.Html 19) -Html $mb.Html
$x = Invoke-QaPostBack $S '/Students/MealBuilder.aspx' @{} $null -EventTarget (AddT $x.Html ([int]$foodAId)) -Html $x.Html
$x = Invoke-QaPostBack $S '/Students/MealBuilder.aspx' @{} $null -EventTarget (AddT $x.Html ([int]$xssId)) -Html $x.Html
$sink = [regex]::Match($x.Html, "aria-label='Servings of QA_TEST_ Hershey[^>]*>").Value
Add-QaResult 'XSS01' '/Students/MealBuilder.aspx:146' 'Stored XSS: Admin food name rendered in plate row attribute' $xss 'Encoded (no new attribute created)' "rendered: $sink" $(if ($sink -match "onmouseover='alert") {'FAIL'} else {'PASS'})
$other = [regex]::Matches($x.Html, 'Hershey[^<]{0,60}') | ForEach-Object { $_.Value } | Select-Object -First 3
Add-QaResult 'XSS02' '/Students/MealBuilder.aspx (cards)' 'Same name in ingredient card text / data-search / aria-label (server control)' $xss 'Encoded' "samples: $($other -join ' || ')" $(if (($other -join '') -match "Hershey&#39;s") {'PASS'} else {'FAIL'})
$man = Invoke-QaGet $A $MF
Add-QaResult 'XSS03' $MF 'Payload food in Admin list' $xss 'Encoded' "encoded in grid=$($man.Html.Contains('Hershey&#39;s x&#39; onmouseover=&#39;alert'))" $(if ($man.Html.Contains('Hershey&#39;s x&#39; onmouseover=&#39;alert')) {'PASS'} else {'FAIL'})

# Save a QA plan that uses QA_TEST_ Food A, then edit the food (historic totals)
$x = Invoke-QaPostBack $S '/Students/MealBuilder.aspx' @{ txtPlanName = 'QA_TEST_ plan with QA food' } 'btnSave' -Html $x.Html
$planUrl = $x.Location
$before = Get-QaText (Invoke-QaGet $S $planUrl).Html 'lblCalories'
$r = SaveFood "${AI}?id=$foodAId" @{ txtFoodName = 'QA_TEST_ Food A'; txtCalories = '300' }
$after = Get-QaText (Invoke-QaGet $S $planUrl).Html 'lblCalories'
Add-QaResult 'AU01' "${AI}?id=" 'Edit ingredient (valid)' 'QA_TEST_ Food A calories 100 -> 300' 'Saved' "HTTP $($r.Status) $($r.Location); DB calories=$(Invoke-QaSql "SELECT Calories FROM FoodItems WHERE FoodItemID=$foodAId")" $(if ($r.Status -eq 302) {'PASS'} else {'FAIL'})
Add-QaResult 'AU02' '/Students/MealPlanDetail.aspx' 'Food edited after it was saved in a plan' "$planUrl" 'Defined behaviour; plan history preserved or clearly labelled' "plan kcal before edit=$before, after edit=$after (saved plan silently changes; page says 'Current totals')" $(if ($before -eq $after) {'PASS'} else {'FAIL'})
$r = SaveFood "${AI}?id=$foodAId" @{ txtFoodName = 'QA_TEST_ Food A'; txtCalories = '-5' }
Add-QaResult 'AU03' "${AI}?id=" 'Edit to an invalid value' 'calories=-5' 'Rejected, value unchanged' "msg='$($r.Msg)'; DB calories=$(Invoke-QaSql "SELECT Calories FROM FoodItems WHERE FoodItemID=$foodAId")" $(if ($r.Status -eq 200 -and (Invoke-QaSql "SELECT Calories FROM FoodItems WHERE FoodItemID=$foodAId") -eq '300.00') {'PASS'} else {'FAIL'})
$g = Invoke-QaGet $A "${AI}?id=99999999"
Add-QaResult 'AU04' "${AI}?id=99999999" 'Edit non-existent ingredient' 'id=99999999' "'Ingredient not found', save disabled" "msg='$(Get-QaText $g.Html 'lblFoodMessage')'; save disabled=$($g.Html -match 'btnSaveFood[^>]*disabled')" $(if ((Get-QaText $g.Html 'lblFoodMessage') -match 'not found') {'PASS'} else {'FAIL'})

# Delete tests on the grid
function DeleteFood([string]$name) {
    $m = Invoke-QaGet $A $MF
    foreach ($row in [regex]::Matches($m.Html, '<tr>.*?</tr>', 'Singleline')) {
        if ($row.Value.Contains('<td>' + [System.Net.WebUtility]::HtmlEncode($name) + '</td>')) {
            $t = [regex]::Match($row.Value, "__doPostBack\(&#39;([^&]+)&#39;,&#39;([^&]*)&#39;\)")
            return @{ R = (Invoke-QaPostBack $A $MF @{} $null -EventTarget $t.Groups[1].Value -EventArgument $t.Groups[2].Value -Html $m.Html); Html = $m.Html; T = $t }
        }
    }
}
$b = Foods; $d = DeleteFood 'QA_TEST_ Food A'
Add-QaResult 'AD01' $MF 'Delete ingredient used in a saved plan' 'QA_TEST_ Food A' 'Blocked with friendly message' "msg='$(Get-QaText $d.R.Html 'lblFoodMessage')'; foods $b->$(Foods)" $(if ($b -eq (Foods) -and (Get-QaText $d.R.Html 'lblFoodMessage') -match 'used in a saved meal plan') {'PASS'} else {'FAIL'})
$b = Foods; $d = DeleteFood 'QA_TEST_ Zero Food'; $hasConfirm = $d.Html.Contains('confirm(&#39;Delete this ingredient')
Add-QaResult 'AD02' $MF 'Delete unused ingredient' 'QA_TEST_ Zero Food' 'Deleted, confirm prompt present' "msg='$(Get-QaText $d.R.Html 'lblFoodMessage')'; foods $b->$(Foods); confirm-prompt=$hasConfirm" $(if ((Foods) -eq $b - 1) {'PASS'} else {'FAIL'})
$b = Foods
$again = Invoke-QaPostBack $A $MF @{} $null -EventTarget $d.T.Groups[1].Value -EventArgument $d.T.Groups[2].Value -Html $d.Html
Add-QaResult 'AD03' $MF 'Delete the same ingredient twice (stale page)' 'replay delete postback' 'Friendly "already deleted", nothing else deleted' "HTTP $($again.Status); msg='$(Get-QaText $again.Html 'lblFoodMessage')'; foods $b->$(Foods)" $(if ($b -eq (Foods) -and $again.Status -eq 200) {'PASS'} else {'FAIL'})
# Edit a record deleted in another session
$g = Invoke-QaGet $A "${AI}?id=$(Invoke-QaSql "SELECT CAST(FoodItemID AS varchar) FROM FoodItems WHERE FoodName=N'QA_TEST_ Decimal Food'")"
$editUrl = "${AI}?id=$(Invoke-QaSql "SELECT CAST(FoodItemID AS varchar) FROM FoodItems WHERE FoodName=N'QA_TEST_ Decimal Food'")"
$null = DeleteFood 'QA_TEST_ Decimal Food'
$d = @{ ddlCategory = $cat; ddlBuilderSection = '2'; ddlServedIn = ''; txtFoodName = 'QA_TEST_ Decimal Food'; txtServing = '100 g'; txtCalories = '1'; txtProtein = '1'; txtCarbs = '1'; txtFat = '1' }
$b = Foods; $r = Invoke-QaPostBack $A $editUrl $d 'btnSaveFood' -Html $g.Html
Add-QaResult 'AU05' $editUrl 'Save an edit after the record was deleted in another tab' 'edit form open, row deleted, then Save' "'no longer exists', nothing re-created" "HTTP $($r.Status); msg='$(Get-QaText $r.Html 'lblFoodMessage')'; foods $b->$(Foods)" $(if ($b -eq (Foods) -and (Get-QaText $r.Html 'lblFoodMessage') -match 'no longer exists') {'PASS'} else {'FAIL'})
"FOOD_A=$foodAId XSS_FOOD=$xssId PLAN=$planUrl"
