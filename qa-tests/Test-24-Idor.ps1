# Phase 2.3b — IDOR and Admin postbacks from a Student session (QA instance).
. (Join-Path $PSScriptRoot 'QaHttp.ps1')
$S1 = New-QaSession; $null = Invoke-QaLogin $S1 'tp078889@mail.apu.edu.my' 'Tp078889@2410'
$S2 = New-QaSession; $null = Invoke-QaLogin $S2 'qa_test_student2@example.com' 'QaTest!2026pw'
$A = New-QaSession; $null = Invoke-QaLogin $A 'admin@learninghub.local' 'AdminTest!2026'
$plan = Invoke-QaSql "SELECT TOP 1 CAST(MealPlanID AS varchar) FROM MealPlans WHERE UserID='002' ORDER BY MealPlanID"
$sub = Invoke-QaSql "SELECT TOP 1 CAST(SubmissionID AS varchar) FROM Submissions WHERE UserID='002' ORDER BY SubmissionID"
$planName = Invoke-QaSql "SELECT PlanName FROM MealPlans WHERE MealPlanID=$plan"

$own = Invoke-QaGet $S1 "/Students/MealPlanDetail.aspx?MealPlanID=$plan"
$other = Invoke-QaGet $S2 "/Students/MealPlanDetail.aspx?MealPlanID=$plan"
$enc = [System.Net.WebUtility]::HtmlEncode($planName)
Add-QaResult 'IDOR1' '/Students/MealPlanDetail.aspx' 'Owner opens own plan' "Student1, MealPlanID=$plan" 'Plan shown' "HTTP $($own.Status); name shown=$($own.Html.Contains($enc))" $(if ($own.Html.Contains($enc)) {'PASS'} else {'FAIL'})
Add-QaResult 'IDOR2' '/Students/MealPlanDetail.aspx' "Student2 opens Student1's plan by ID" "Student2, MealPlanID=$plan" 'Denied / not found' "HTTP $($other.Status); leaked name=$($other.Html.Contains($enc)); msg contains 'not found'=$($other.Html -match 'Meal plan not found')" $(if (-not $other.Html.Contains($enc) -and $other.Html -match 'not found') {'PASS'} else {'FAIL'})
$own = Invoke-QaGet $S1 "/Students/QuizResult.aspx?SubmissionID=$sub"; $other = Invoke-QaGet $S2 "/Students/QuizResult.aspx?SubmissionID=$sub"
Add-QaResult 'IDOR3' '/Students/QuizResult.aspx' "Student2 opens Student1's quiz submission by ID" "Student2, SubmissionID=$sub" 'Result not found; no score shown' "owner sees panel=$($own.Html -match 'Saved score'); other sees panel=$($other.Html -match 'Saved score'); other msg='Result not found'=$($other.Html -match 'Result not found')" $(if ($own.Html -match 'Saved score' -and $other.Html -notmatch 'Saved score' -and $other.Html -match 'Result not found') {'PASS'} else {'FAIL'})
$l = Invoke-QaGet $S2 '/Students/MyMealPlans.aspx'
Add-QaResult 'IDOR4' '/Students/MyMealPlans.aspx' 'List shows only own plans (new user)' 'Student2' 'Empty state, no other users plans' "contains Student1 plan=$($l.Html.Contains($enc)); empty text=$($l.Html -match 'no saved meal plans')" $(if (-not $l.Html.Contains($enc) -and $l.Html -match 'no saved meal plans') {'PASS'} else {'FAIL'})
$dash = Invoke-QaGet $S2 '/Students/Dashboard.aspx'
Add-QaResult 'IDOR5' '/Students/Dashboard.aspx' 'Dashboard shows only own activity' 'Student2' 'Zero counts, no other data' "contains Student1 plan=$($dash.Html.Contains($enc)); visible='$(([regex]::Match((Get-QaVisibleText $dash.Html), 'Lessons completed.*?Saved meal plans: \d+')).Value)'" $(if (-not $dash.Html.Contains($enc)) {'PASS'} else {'FAIL'})

# Admin postbacks replayed from a Student session (would delete a QA_TEST_ user if the guard failed)
$target = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'qa_test_sqli''--@example.com'"
$mu = Invoke-QaGet $A '/Admin/ManageUsers.aspx'
$rows = [regex]::Matches($mu.Html, '<tr>.*?</tr>', 'Singleline')
$idx = -1; for ($i = 0; $i -lt $rows.Count; $i++) { if ($rows[$i].Value -match ">$target<") { $idx = $i - 1 } }
$delTarget = [regex]::Match($rows[$idx + 1].Value, "__doPostBack\(&#39;([^&]+)&#39;,&#39;(Delete\$\d+)&#39;\)")
$r = Invoke-QaPostBack $S1 '/Admin/ManageUsers.aspx' @{} $null -EventTarget $delTarget.Groups[1].Value -EventArgument $delTarget.Groups[2].Value -Html $mu.Html
$still = Invoke-QaSql "SELECT COUNT(*) FROM Users WHERE UserID='$target'"
Add-QaResult 'AZ-PB1' '/Admin/ManageUsers.aspx' 'Admin Delete-user postback sent with Student session' "replayed Admin form, __EVENTARGUMENT=$($delTarget.Groups[2].Value) (QA_TEST_ user $target)" 'Rejected; user not deleted' "HTTP $($r.Status) -> $($r.Location); user still exists=$still" $(if ($r.Location -eq '/Students/Dashboard.aspx' -and $still -eq '1') {'PASS'} else {'FAIL'})
$r = Invoke-QaPostBack (New-QaSession) '/Admin/ManageUsers.aspx' @{} $null -EventTarget $delTarget.Groups[1].Value -EventArgument $delTarget.Groups[2].Value -Html $mu.Html
$still = Invoke-QaSql "SELECT COUNT(*) FROM Users WHERE UserID='$target'"
Add-QaResult 'AZ-PB2' '/Admin/ManageUsers.aspx' 'Same Admin postback with no session (Guest)' 'replayed form, no cookies' 'Redirect to login; user not deleted' "HTTP $($r.Status) -> $($r.Location); user still exists=$still" $(if ($r.Location -eq '/Account/Login.aspx' -and $still -eq '1') {'PASS'} else {'FAIL'})
$mf = Invoke-QaGet $A '/Admin/AddIngredient.aspx'
$before = Invoke-QaSql 'SELECT COUNT(*) FROM FoodItems'
$r = Invoke-QaPostBack $S2 '/Admin/AddIngredient.aspx' @{ ddlCategory = '1'; txtFoodName = 'QA_TEST_ should not exist'; txtServing = '100 g'; txtCalories = '1'; txtProtein = '1'; txtCarbs = '1'; txtFat = '1' } 'btnSaveFood' -Html $mf.Html
$after = Invoke-QaSql 'SELECT COUNT(*) FROM FoodItems'
Add-QaResult 'AZ-PB3' '/Admin/AddIngredient.aspx' 'Insert-food postback from Student2 session' 'replayed Admin form' 'Rejected; no insert' "HTTP $($r.Status) -> $($r.Location); FoodItems $before -> $after" $(if ($before -eq $after -and $r.Location -eq '/Students/Dashboard.aspx') {'PASS'} else {'FAIL'})
# Student posts to another student's resources: there are no student-side edit/delete endpoints to attack (feature absent)
Add-QaResult 'IDOR6' '/Students/MyMealPlans.aspx' "Edit/delete another student's plan" 'n/a' 'Denied' 'No edit/delete endpoint exists for students (see feature gap BUG on plan Update/Delete)' 'N/A' 'STATIC'
