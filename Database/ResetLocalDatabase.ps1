<#
.SYNOPSIS
Rebuilds the local LearningHub database from the checked-in SQL scripts.
.DESCRIPTION
DELETES all data in WAPP_G4 on (localdb)\MSSQLLocalDB. Stop IIS Express first.
An existing database is backed up and the backup verified before deletion.
Type RESET WAPP_G4 when prompted. There is deliberately no confirmation bypass.
If rebuilding fails, the script stops and prints the backup path for recovery.
Lesson media files on disk are retained; their database references are reset.
.EXAMPLE
.\Database\ResetLocalDatabase.ps1 -WhatIf
.EXAMPLE
.\Database\ResetLocalDatabase.ps1 -SeedDemoData
#>
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param([switch]$SeedDemoData)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$server = '(localdb)\MSSQLLocalDB'
$database = 'WAPP_G4'
$projectRoot = Split-Path -Parent $PSScriptRoot

# Explicit order: do not run migration/repair scripts intended for old user IDs.
$scripts = @('CreateDatabase.sql')
if ($SeedDemoData) {
    # Insert before email verification migration so demo accounts are verified.
    $scripts += 'SeedTestAccounts.sql'
}
$scripts += @(
    'AddPhase1MealTables.sql',
    'AddQuizQuestionTypes.sql',
    'AddLessonSections.sql',
    'AddLessonMediaFiles.sql',
    'AddLessonBlocks.sql',
    'AddEmailVerificationCodes.sql',
    'AddMealPlanItemNutrition.sql',
    'AddPasswordResetCodes.sql'
)
if ($SeedDemoData) {
    $scripts += @('SeedPhase3Lessons.sql', 'SeedPhase4Quizzes.sql', 'SeedPhase5Foods.sql')
}
# This migration classifies the sample foods, so it follows the optional food seed.
$scripts += @('AddMealBuilderSections.sql', 'AddDataIntegrityConstraints.sql')

foreach ($script in $scripts) {
    if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot $script) -PathType Leaf)) {
        throw "Required SQL file is missing: $script"
    }
}

Write-Host "Target: $server / $database"
Write-Host ('SQL scripts: ' + ($scripts -join ', '))
if (-not $PSCmdlet.ShouldProcess("$server / $database", 'Back up, delete and rebuild the database')) {
    return
}

$sqlcmd = (Get-Command sqlcmd -CommandType Application -ErrorAction Stop).Source
function Invoke-LocalSql {
    param([string]$DatabaseName = 'master', [string]$Query, [string]$File)
    $arguments = @('-S', $server, '-E', '-b', '-r', '1', '-l', '15', '-d', $DatabaseName)
    if ($File) { $arguments += @('-i', $File, '-f', '65001') }
    else { $arguments += @('-Q', $Query) }
    & $sqlcmd @arguments
    if ($LASTEXITCODE -ne 0) {
        throw "SQL operation failed (exit $LASTEXITCODE). No further scripts will run."
    }
}

Write-Warning 'All current accounts, lessons, quiz results, discussions and meal plans will be deleted. Stop IIS Express before continuing.'
if ((Read-Host 'Type RESET WAPP_G4 to continue') -cne 'RESET WAPP_G4') {
    Write-Host 'Cancelled. Database unchanged.'
    return
}

$backupFile = $null
try {
    $exists = Invoke-LocalSql -Query "SET NOCOUNT ON; SELECT CASE WHEN DB_ID(N'WAPP_G4') IS NULL THEN 'ABSENT' ELSE 'PRESENT' END;"
    if (($exists -join "`n") -match '\bPRESENT\b') {
        $backupDirectory = Join-Path $projectRoot 'App_Data\Backups'
        New-Item -ItemType Directory -Force -Path $backupDirectory | Out-Null
        $backupFile = Join-Path $backupDirectory ('WAPP_G4-before-reset-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '.bak')
        $sqlBackupPath = $backupFile.Replace("'", "''")
        Invoke-LocalSql -Query "BACKUP DATABASE [WAPP_G4] TO DISK = N'$sqlBackupPath' WITH COPY_ONLY, CHECKSUM; RESTORE VERIFYONLY FROM DISK = N'$sqlBackupPath' WITH CHECKSUM;"
        Write-Host "Verified backup: $backupFile"
    }

    # SINGLE_USER disconnects remaining local clients. Only the fixed project DB is targeted.
    Invoke-LocalSql -Query "IF DB_ID(N'WAPP_G4') IS NOT NULL BEGIN ALTER DATABASE [WAPP_G4] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [WAPP_G4]; END;"
    Invoke-LocalSql -Query 'CREATE DATABASE [WAPP_G4];'
    foreach ($script in $scripts) {
        Write-Host "Running $script"
        Invoke-LocalSql -DatabaseName $database -File (Join-Path $PSScriptRoot $script)
    }

    Invoke-LocalSql -DatabaseName $database -Query @"
SET NOCOUNT ON;
IF (SELECT COUNT(*) FROM sys.tables WHERE schema_id = SCHEMA_ID('dbo')) <> 18
    THROW 53000, 'Expected 18 application tables after rebuild.', 1;
IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE is_disabled=1 OR is_not_trusted=1)
   OR EXISTS (SELECT 1 FROM sys.check_constraints WHERE is_disabled=1 OR is_not_trusted=1)
    THROW 53001, 'A database constraint is disabled or untrusted.', 1;
DBCC CHECKDB ('WAPP_G4') WITH NO_INFOMSGS;
SELECT name AS ApplicationTable FROM sys.tables ORDER BY name;
"@
    Write-Host 'Local WAPP_G4 rebuild completed and verified.'
    if ($SeedDemoData) { Write-Host 'Demo accounts, lessons, quizzes and foods were loaded. See README.md for local test credentials.' }
}
catch {
    if ($backupFile) { Write-Warning "Recovery backup (retained): $backupFile" }
    throw
}
