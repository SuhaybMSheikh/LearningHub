param([string]$BaseUrl='http://localhost:62441',
    [string]$EmailPickupDirectory = $env:LEARNINGHUB_EMAIL_PICKUP_DIRECTORY,
    [string]$DatabaseConnectionString = 'Data Source=(localdb)\MSSQLLocalDB;Initial Catalog=WAPP_G4;Integrated Security=True')
$ErrorActionPreference='Stop'
$source=Get-Content "$PSScriptRoot/Test-LessonSections.ps1" -Raw
$start=$source.IndexOf('$ErrorActionPreference');$end=$source.IndexOf("`ntry {")
Invoke-Expression ($source.Substring($start,$end-$start).Replace('$PSScriptRoot',$PSScriptRoot))
$food=0;$category=0;$plan=0;$post=0;$lesson=0
function Delete-Grid($path,$grid) {
    $html=[System.Net.WebUtility]::HtmlDecode((Read-Body (Get-Page $admin $path)))
    $match=[regex]::Match($html,"__doPostBack\('([^']*"+$grid+"[^']*)','([^']*)'\)")
    if(-not $match.Success){throw "No delete action found for $grid"}
    return Post-Form $admin $path @{'__EVENTTARGET'=$match.Groups[1].Value;'__EVENTARGUMENT'=$match.Groups[2].Value}
}
try {
    $null = Complete-Login $admin 'admin.test@learninghub.local' 'AdminTest!2026' '/Admin/Dashboard.aspx'
    $null = Complete-Login $student 'student.test@learninghub.local' 'StudentTest!2026' '/Students/Dashboard.aspx'
    foreach($path in @('/Admin/AddIngredient.aspx','/Admin/DiscussionDetail.aspx')) {
        Check ([int](Get-Page $student $path).StatusCode -eq 302) "Student cannot access $path"
        Check ([int](Get-Page $guest $path).StatusCode -eq 302) "Guest cannot access $path"
    }
    $token=[Guid]::NewGuid().ToString('N');$name='Test ingredient '+$token;$categoryName='Test category '+$token
    $values=@{
        'ctl00$MainContent$txtFoodName'=$name;'ctl00$MainContent$txtNewCategory'=$categoryName
        'ctl00$MainContent$ddlCategory'='';'ctl00$MainContent$txtServing'='100 g'
        'ctl00$MainContent$txtCalories'='100';'ctl00$MainContent$txtProtein'='10.5'
        'ctl00$MainContent$txtCarbs'='15';'ctl00$MainContent$txtFat'='2'
        'ctl00$MainContent$btnSaveFood'='Add ingredient'
    }
    $response=Post-Form $admin '/Admin/AddIngredient.aspx' $values
    Check ([int]$response.StatusCode -eq 302) 'Ingredient saves with inline category'
    $food=[int](Query "SELECT FoodItemID FROM FoodItems WHERE FoodName='$name'");$category=[int](Query "SELECT FoodCategoryID FROM FoodItems WHERE FoodItemID=$food")
    Check ($food -gt 0) 'Ingredient inserted'
    $list=Read-Body (Get-Page $admin '/Admin/ManageFood.aspx')
    Check ($list.Contains($name) -and -not $list.Contains('gvCategories')) 'Ingredient list shows saved food without category management table'
    $builder=Read-Body (Get-Page $student '/Students/MealBuilder.aspx')
    Check ($builder.Contains($name)) 'Ingredient is visible in student Meal Builder'
    $editor=Read-Body (Get-Page $admin "/Admin/AddIngredient.aspx?id=$food")
    Check ($editor.Contains('10.5') -and $editor.Contains($name)) 'Ingredient editor loads saved serving nutrition'
    $values['ctl00$MainContent$txtCalories']='120';$values['ctl00$MainContent$txtNewCategory']='';$values['ctl00$MainContent$ddlCategory']=[string]$category
    Check ([int](Post-Form $admin "/Admin/AddIngredient.aspx?id=$food" $values).StatusCode -eq 302) 'Ingredient edit saves'
    Check ((Query "SELECT Calories FROM FoodItems WHERE FoodItemID=$food") -eq 120) 'Nutrition update persisted'
    $values['ctl00$MainContent$txtCalories']='-1'
    $response=Post-Form $admin "/Admin/AddIngredient.aspx?id=$food" $values
    Check ([int]$response.StatusCode -eq 200 -and (Query "SELECT Calories FROM FoodItems WHERE FoodItemID=$food") -eq 120) 'Negative nutrition rejected without changing food'
    $studentId=[string](Query "SELECT UserID FROM Users WHERE Email='student.test@learninghub.local'")
    $plan=[int](Query "INSERT INTO MealPlans(UserID,PlanName) OUTPUT INSERTED.MealPlanID VALUES('$studentId','Temporary test plan')")
    $null=Query "INSERT INTO MealPlanItems(MealPlanID,FoodItemID,Servings) VALUES($plan,$food,1)"
    # Filter the list so the target food is the only row before invoking its command.
    $filtered=Post-Form $admin '/Admin/ManageFood.aspx' @{'ctl00$MainContent$btnFilter'='Filter';'ctl00$MainContent$txtSearch'=$name;'ctl00$MainContent$ddlCategory'='0'}
    $filteredHtml=[System.Net.WebUtility]::HtmlDecode((Read-Body $filtered))
    $match=[regex]::Match($filteredHtml,"__doPostBack\('([^']*gvFoods[^']*)','([^']*)'\)")
    # Fetch fresh filtered ViewState explicitly rather than applying a command to the unfiltered page.
    $form=[System.Collections.Generic.Dictionary[string,string]]::new()
    foreach($m in [regex]::Matches($filteredHtml,'<input[^>]*type="hidden"[^>]*>')){$k=[regex]::Match($m.Value,'name="([^"]+)"').Groups[1].Value;$v=[regex]::Match($m.Value,'value="([^"]*)"').Groups[1].Value;$form[$k]=$v}
    $form['__EVENTTARGET']=$match.Groups[1].Value;$form['__EVENTARGUMENT']=$match.Groups[2].Value
    $form['ctl00$MainContent$txtSearch']=$name;$form['ctl00$MainContent$ddlCategory']='0'
    $response=$admin.PostAsync($BaseUrl+'/Admin/ManageFood.aspx',[System.Net.Http.FormUrlEncodedContent]::new($form)).GetAwaiter().GetResult()
    Check ((Read-Body $response).Contains('used in a saved meal plan') -and (Query "SELECT COUNT(*) FROM FoodItems WHERE FoodItemID=$food") -eq 1) 'Used ingredient cannot be deleted'
    $lesson=[int](Query "SELECT TOP 1 ResourceID FROM LearningResources ORDER BY ResourceID")
    $post=[int](Query "INSERT INTO DiscussionPosts(UserID,ResourceID,Content) OUTPUT INSERTED.PostID VALUES('$studentId',$lesson,'Thread $token')")
    $null=Query "INSERT INTO Comments(PostID,UserID,Content) VALUES($post,'$studentId','Reply $token'),($post,'$studentId','Second reply')"
    $list=Read-Body (Post-Form $admin '/Admin/ManageDiscussions.aspx' @{'ctl00$MainContent$btnFilter'='Filter';'ctl00$MainContent$txtSearch'="Reply $token";'ctl00$MainContent$ddlLesson'=[string]$lesson})
    Check ($list.Contains("DiscussionDetail.aspx?id=$post")) 'Discussion search finds reply content in its thread'
    $detail=Read-Body (Get-Page $admin "/Admin/DiscussionDetail.aspx?id=$post")
    Check ($detail.Contains("Thread $token") -and $detail.Contains("Reply $token") -and $detail.Contains('Second reply')) 'Review page shows full post and replies'
    $response=Delete-Grid "/Admin/DiscussionDetail.aspx?id=$post" 'gvReplies'
    Check ((Read-Body $response).Contains('Reply deleted.') -and (Query "SELECT COUNT(*) FROM Comments WHERE PostID=$post") -eq 1) 'Reply moderation deletes only selected reply'
    $response=Post-Form $admin "/Admin/DiscussionDetail.aspx?id=$post" @{'ctl00$MainContent$btnDelete'='Delete thread and replies'}
    Check ([int]$response.StatusCode -eq 302 -and (Query "SELECT COUNT(*) FROM DiscussionPosts WHERE PostID=$post") -eq 0 -and (Query "SELECT COUNT(*) FROM Comments WHERE PostID=$post") -eq 0) 'Deleting a thread removes its remaining replies atomically'
    $missing=Read-Body (Get-Page $admin "/Admin/DiscussionDetail.aspx?id=$post")
    Check ($missing.Contains('Discussion not found')) 'Deleted thread review gives a clear message' 
    Write-Output "Passed $script:checks management checks."
}
finally {
    if($post -gt 0){$null=Query "DELETE FROM Comments WHERE PostID=$post";$null=Query "DELETE FROM DiscussionPosts WHERE PostID=$post"}
    if($plan -gt 0){$null=Query "DELETE FROM MealPlanItems WHERE MealPlanID=$plan";$null=Query "DELETE FROM MealPlans WHERE MealPlanID=$plan"}
    if($food -gt 0){$null=Query "DELETE FROM FoodItems WHERE FoodItemID=$food"}
    if($category -gt 0){$null=Query "DELETE FROM FoodCategories WHERE FoodCategoryID=$category AND NOT EXISTS(SELECT 1 FROM FoodItems WHERE FoodCategoryID=$category)"}
    $connection.Dispose();$admin.Dispose();$student.Dispose();$guest.Dispose()
}
