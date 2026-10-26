param([string]$BaseUrl = 'http://localhost:5088',
    [string]$EmailPickupDirectory = $env:LEARNINGHUB_EMAIL_PICKUP_DIRECTORY,
    [string]$DatabaseConnectionString = 'Data Source=(localdb)\MSSQLLocalDB;Initial Catalog=WAPP_G4;Integrated Security=True')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Net.Http
$helpers = (Get-Content "$PSScriptRoot/Test-Authentication.ps1" -Raw).Split('$adminPaths =')[0]
$helpers = $helpers.Substring($helpers.IndexOf('$ErrorActionPreference'))
Invoke-Expression $helpers
$admin = New-Client
$student = New-Client
$guest = New-Client
$id = 0
$newCategory = 'Category workflow test ' + [Guid]::NewGuid().ToString('N')
$connection = [System.Data.SqlClient.SqlConnection]::new($DatabaseConnectionString)
$connection.Open()
function Query($sql) {
    $command = $connection.CreateCommand(); $command.CommandText = $sql
    return $command.ExecuteScalar()
}
function Save-Lesson($path, $values, [bool]$image = $false, [string]$uploadField = 'sectionImage_0') {
    $html = Read-Body (Get-Page $admin $path)
    Check ($html.Contains('section-data')) 'Lesson editor loads' | Out-Host
    $form = [System.Net.Http.MultipartFormDataContent]::new()
    foreach ($match in [regex]::Matches($html, '<input[^>]*type="hidden"[^>]*>')) {
        $name = [regex]::Match($match.Value, 'name="([^"]+)"').Groups[1].Value
        $value = [System.Net.WebUtility]::HtmlDecode([regex]::Match($match.Value, 'value="([^"]*)"').Groups[1].Value)
        if ($name -and -not $values.ContainsKey($name)) { $form.Add([System.Net.Http.StringContent]::new($value), $name) }
    }
    foreach ($key in $values.Keys) { $form.Add([System.Net.Http.StringContent]::new([string]$values[$key]), $key) }
    if ($image) {
        $bytes = [Convert]::FromBase64String('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAusB9Wl6VAAAAABJRU5ErkJggg==')
        $file = [System.Net.Http.ByteArrayContent]::new($bytes)
        $file.Headers.ContentType = [System.Net.Http.Headers.MediaTypeHeaderValue]::new('image/png')
        $form.Add($file, $uploadField, 'test.png')
    }
    return $admin.PostAsync($BaseUrl + $path, $form).GetAwaiter().GetResult()
}
try {
    $null = Complete-Login $admin 'admin.test@learninghub.local' 'AdminTest!2026' '/Admin/Dashboard.aspx'
    $null = Complete-Login $student 'student.test@learninghub.local' 'StudentTest!2026' '/Students/Dashboard.aspx'
    Check ([int](Get-Page $guest '/Admin/AddLesson.aspx').StatusCode -eq 302) 'Guest cannot open editor'
    Check ([int](Get-Page $student '/Admin/AddLesson.aspx').StatusCode -eq 302) 'Student cannot open editor'
    $title = 'Lesson workflow test ' + [Guid]::NewGuid().ToString('N')
    $values = @{
        'ctl00$MainContent$txtTitle' = $title
        'ctl00$MainContent$txtSummary' = ''
        'ctl00$MainContent$ddlCategory' = [string](Query 'SELECT TOP 1 CategoryID FROM Categories ORDER BY CategoryID')
        'ctl00$MainContent$btnSave' = 'Save lesson'
        sectionOrder = '0,1'; sectionTitle_0 = 'First section'; sectionBody_0 = 'Image and text section'
        sectionTitle_1 = 'Second section'; sectionBody_1 = 'Second section body'
    }
    $response = Save-Lesson '/Admin/AddLesson.aspx' $values $true
    Check ([int]$response.StatusCode -eq 302) 'Lesson saves with media'
    $id = [int](Query "SELECT MAX(ResourceID) FROM LearningResources WHERE Title='$title'")
    Check ($id -gt 0) 'Lesson inserted'
    Check ((Query "SELECT Description FROM LearningResources WHERE ResourceID=$id").Contains('Image and text section')) 'Empty introduction generates preview from section text'
    Check ((Query "SELECT COUNT(*) FROM LessonSections WHERE ResourceID=$id") -eq 2) 'Two sections saved'
    foreach ($role in @(@{ Name='Admin'; Client=$admin }, @{ Name='Student'; Client=$student })) {
        $browse = Read-Body (Get-Page $role.Client '/Public/Browse.aspx')
        Check ($browse.Contains($title)) ($role.Name + ' sees new lesson in Browse Lessons')
        $browse = Read-Body (Post-Form $role.Client '/Public/Browse.aspx' @{
            'ctl00$MainContent$txtSearch' = $title
            'ctl00$MainContent$ddlCategory' = ''
            'ctl00$MainContent$btnSearch' = 'Find lessons'
        })
        Check ($browse.Contains($title)) ($role.Name + ' finds new lesson by title')
    }
    $media = [int](Query "SELECT MediaID FROM LessonMedia m JOIN LessonSections s ON s.SectionID=m.SectionID WHERE ResourceID=$id")
    $storedFile = [string](Query "SELECT FilePath FROM LessonMedia WHERE MediaID=$media")
    Check ($storedFile -ne '' -and (Test-Path (Join-Path "$PSScriptRoot/../App_Data/LessonMedia" $storedFile))) 'Uploaded media stored in project folder'
    Check ((Query "SELECT COUNT(*) FROM LessonMedia WHERE MediaID=$media AND FileData IS NULL") -eq 1) 'New media bytes are not stored in SQL Server'
    $body = Read-Body (Get-Page $student ('/Students/LessonViewer.aspx?LessonID=' + $id))
    Check ($body.Contains('First section') -and $body.Contains('Second section') -and $body.Contains('LessonMedia.ashx?id=')) 'Student sees sections and image'
    Check ([int](Get-Page $guest ('/LessonMedia.ashx?id=' + $media)).StatusCode -eq 401) 'Media requires authentication'
    Check ([int](Get-Page $student ('/LessonMedia.ashx?id=' + $media)).StatusCode -eq 200) 'Student can load media'
    $rangeRequest = [System.Net.Http.HttpRequestMessage]::new([System.Net.Http.HttpMethod]::Get, $BaseUrl + '/LessonMedia.ashx?id=' + $media)
    $rangeRequest.Headers.Add('Range','bytes=0-7')
    $rangeResponse = $student.SendAsync($rangeRequest).GetAwaiter().GetResult()
    Check ([int]$rangeResponse.StatusCode -eq 206 -and $rangeResponse.Content.Headers.ContentLength -eq 8) 'Media supports byte ranges'
    $values.sectionId_0 = [string](Query "SELECT SectionID FROM LessonSections WHERE ResourceID=$id AND SortOrder=1")
    $values.sectionId_1 = [string](Query "SELECT SectionID FROM LessonSections WHERE ResourceID=$id AND SortOrder=2")
    $values.sectionOrder = '1,0'
    Check ([int](Save-Lesson ('/Admin/AddLesson.aspx?id=' + $id) $values).StatusCode -eq 302) 'Edit saves without reupload'
    Check ((Query "SELECT Title FROM LessonSections WHERE ResourceID=$id AND SortOrder=1") -eq 'Second section') 'Sections reordered'
    Check ((Query "SELECT COUNT(*) FROM LessonMedia m JOIN LessonSections s ON s.SectionID=m.SectionID WHERE ResourceID=$id") -eq 1) 'Existing media retained'
    $values.sectionId_0 = [string](Query "SELECT SectionID FROM LessonSections WHERE ResourceID=$id AND SortOrder=2")
    $values.sectionOrder = '0'
    $values.removeImage_0 = 'yes'
    Check ([int](Save-Lesson ('/Admin/AddLesson.aspx?id=' + $id) $values).StatusCode -eq 302) 'Remove section and image saves'
    Check ((Query "SELECT COUNT(*) FROM LessonSections WHERE ResourceID=$id") -eq 1) 'Section removed'
    Check ((Query "SELECT COUNT(*) FROM LessonMedia m JOIN LessonSections s ON s.SectionID=m.SectionID WHERE ResourceID=$id") -eq 0) 'Image removed'
    Check (-not (Test-Path (Join-Path "$PSScriptRoot/../App_Data/LessonMedia" $storedFile))) 'Removed media file cleaned up'
    $values.sectionTitle_0 = ''
    $response = Save-Lesson ('/Admin/AddLesson.aspx?id=' + $id) $values
    Check ([int]$response.StatusCode -eq 200 -and (Read-Body $response).Contains('Each section needs')) 'Invalid section rejected'
    Check ((Query "SELECT Title FROM LessonSections WHERE ResourceID=$id") -eq 'First section') 'Rejected save preserves database'
    $values.sectionTitle_0 = 'First section'
    $values['ctl00$MainContent$ddlCategory'] = ''
    $values['ctl00$MainContent$txtNewCategory'] = $newCategory
    Check ([int](Save-Lesson ('/Admin/AddLesson.aspx?id=' + $id) $values).StatusCode -eq 302) 'Lesson saves with a new category without dropdown selection'
    Check ((Query "SELECT c.CategoryName FROM LearningResources r JOIN Categories c ON c.CategoryID=r.CategoryID WHERE ResourceID=$id") -eq $newCategory) 'New category assigned to lesson'
    Check ([int](Save-Lesson ('/Admin/AddLesson.aspx?id=' + $id) $values).StatusCode -eq 302) 'Existing category name can be reused'
    Check ((Query "SELECT COUNT(*) FROM Categories WHERE CategoryName='$newCategory'") -eq 1) 'Matching category name does not create duplicate'
    $list = Read-Body (Get-Page $admin '/Admin/ManageResources.aspx')
    Check ($list.Contains($title)) 'Saved lesson appears when search is empty'
    $filtered = Read-Body (Post-Form $admin '/Admin/ManageResources.aspx' @{
        'ctl00$MainContent$txtSearch' = $title
        'ctl00$MainContent$ddlFilterCategory' = '0'
        'ctl00$MainContent$btnFilter' = 'Filter'
    })
    Check ($filtered.Contains($title)) 'Saved lesson appears when searching its title'
    $filtered = Read-Body (Post-Form $admin '/Admin/ManageResources.aspx' @{
        'ctl00$MainContent$txtSearch' = 'No matching lesson ' + [Guid]::NewGuid().ToString('N')
        'ctl00$MainContent$ddlFilterCategory' = '0'
        'ctl00$MainContent$btnFilter' = 'Filter'
    })
    Check (-not $filtered.Contains($title) -and $filtered.Contains('No lessons found')) 'Unmatched search displays empty state'
    Check ($list.Contains('Search lessons') -and $list.Contains('All categories') -and -not $list.Contains('gvCategories')) 'Lesson library has filters and no category table'
    Write-Output "Passed $script:checks lesson checks."
}
finally {
    if ($id -gt 0) { $null = Query "DELETE FROM LearningResources WHERE ResourceID=$id" }
    $null = Query "DELETE FROM Categories WHERE CategoryName='$newCategory' AND NOT EXISTS (SELECT 1 FROM LearningResources WHERE CategoryID=Categories.CategoryID)"
    $connection.Dispose(); $admin.Dispose(); $student.Dispose(); $guest.Dispose()
}
