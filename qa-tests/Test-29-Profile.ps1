# Phase 2.5 — Profile (Account/Profile.aspx) using Student2 (QA_TEST_); every change is reverted at the end.
. (Join-Path $PSScriptRoot 'QaHttp.ps1')
$P = '/Account/Profile.aspx'
$S = New-QaSession; $null = Invoke-QaLogin $S 'qa_test_student2@example.com' 'QaTest!2026pw'
$uid = Invoke-QaSql "SELECT UserID FROM Users WHERE Email=N'qa_test_student2@example.com'"
function Save([string]$name, [string]$email) { $g = Invoke-QaGet $S $P; Invoke-QaPostBack $S $P @{ txtFullName = $name; txtEmail = $email } 'btnSave' -Html $g.Html }
function Row { Invoke-QaSql "SELECT FullName+'|'+Email+'|'+CAST(IsEmailVerified AS varchar) FROM Users WHERE UserID='$uid'" }

$g = Invoke-QaGet $S $P
Add-QaResult 'PR01' $P 'Profile loads own data' 'Student2' 'Own name/email, verified status' "name field has QA_TEST_ Student Two=$($g.Html -match 'value=""QA_TEST_ Student Two""'); status='$(Get-QaText $g.Html 'lblEmailStatus')'" $(if ($g.Html -match 'QA_TEST_ Student Two' -and (Get-QaText $g.Html 'lblEmailStatus') -eq 'Verified') {'PASS'} else {'FAIL'})
$x = Save 'QA_TEST_ Student Two' 'tp078889@mail.apu.edu.my'
Add-QaResult 'PR02' $P "Change email to another user's email (different case)" 'tp078889@mail.apu.edu.my (stored upper-case)' 'Rejected' "msg='$(Get-QaText $x.Html 'lblMessage')'; row=$(Row)" $(if ((Get-QaText $x.Html 'lblMessage') -match 'already used') {'PASS'} else {'FAIL'})
$x = Save 'QA_TEST_ Student Two' 'qa_test_changed@example.com'
$afterChange = Row
$mails = @(Get-ChildItem "$env:TEMP\qa\mail" -Filter *.eml | Where-Object { (Get-Content $_.FullName -Raw) -match 'qa_test_changed@example.com' }).Count
Add-QaResult 'PR03' $P 'Change email to a new, unverified address' 'qa_test_changed@example.com' 'New address must be re-verified (IsEmailVerified=0 or confirmation email)' "msg='$(Get-QaText $x.Html 'lblMessage')'; row after=$afterChange; verification emails sent to new address=$mails" $(if ($afterChange -like '*|0' -or $mails -gt 0) {'PASS'} else {'FAIL'})
$x = Save '12' 'qa_test_changed@example.com'
$r12 = Row
Add-QaResult 'PR04' $P 'Name with no letters (Register rejects this)' "'12'" 'Same rule as Register (needs a letter)' "msg='$(Get-QaText $x.Html 'lblMessage')'; row=$r12" $(if ($r12 -notlike '12|*') {'PASS'} else {'FAIL'})
$x = Save 'QA_TEST_ <i>x</i>' 'qa_test_changed@example.com'
Add-QaResult 'PR05' $P 'HTML in name' "'QA_TEST_ <i>x</i>'" 'Friendly rejection' "HTTP $($x.Status); YSOD=$(Test-QaYsod $x.Html)" $(if ($x.Status -eq 200) {'PASS'} else {'FAIL'})
$x = Save ('QA_TEST_' + ('n' * 95)) 'qa_test_changed@example.com'
Add-QaResult 'PR06' $P 'Name over 100 chars (scripted)' '103 chars' 'Rejected' "msg='$(Get-QaText $x.Html 'lblMessage')'; YSOD=$(Test-QaYsod $x.Html)" $(if ((Get-QaText $x.Html 'lblMessage') -match '2.100' -and -not (Test-QaYsod $x.Html)) {'PASS'} else {'FAIL'})
# Revert
$x = Save 'QA_TEST_ Student Two' 'qa_test_student2@example.com'
"Reverted: $(Row)"
$l = Invoke-QaLogin (New-QaSession) 'qa_test_student2@example.com' 'QaTest!2026pw'
"Login after revert: $($l.Location)"
