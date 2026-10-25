# unbloat.ps1 - reverse debloat.ps1 Safe changes. Preview by default; -Apply to execute.
param([switch]$Apply, [string]$BackupDir)
$ErrorActionPreference = 'Stop'

if (-not $BackupDir) {
    # New backups live outside the repo; fall back to the legacy repo-local folder.
    $root = Join-Path $env:USERPROFILE '.dotfiles-windows-backup'
    if (-not (Test-Path $root)) { $root = Join-Path $PSScriptRoot '..\backup' }
    $latest = Get-ChildItem $root -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1
    if ($latest) { $BackupDir = $latest.FullName }
}
if (-not $BackupDir -or -not (Test-Path $BackupDir)) {
    Write-Host 'No backup folder found. Pass -BackupDir <path> (see dotfiles-windows/backup/<timestamp>).'; exit 1
}
Write-Host "Backup: $BackupDir"

if (-not $Apply) {
    Write-Host '[dry-run] Would: reg import each .reg, re-enable recorded tasks, restore service start types from services-before.csv.'
    Write-Host 'Removed Appx apps are NOT auto-restored; reinstall from Microsoft Store or: winget install --id <id>.'
    Write-Host 'Re-run with -Apply to execute registry/task/service restore.'
    exit 0
}
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Write-Host 'ERROR: -Apply requires an elevated shell.'; exit 1 }

Get-ChildItem $BackupDir -Filter *.reg | ForEach-Object { & reg.exe import $_.FullName; Write-Host "imported $($_.Name)" }
$tasksCsv = Join-Path $BackupDir 'tasks-before.csv'
if (Test-Path $tasksCsv) {
    Import-Csv $tasksCsv | Where-Object { $_.State -ne 'Disabled' } | ForEach-Object {
        Enable-ScheduledTask -TaskName $_.TaskName -TaskPath $_.TaskPath -ErrorAction SilentlyContinue | Out-Null
        Write-Host "task enabled $($_.TaskPath)$($_.TaskName)"
    }
}
$svcCsv = Join-Path $BackupDir 'services-before.csv'
if (Test-Path $svcCsv) {
    Import-Csv $svcCsv | Where-Object { $_.Name -in @('DiagTrack','dmwappushservice','WSearch','SysMain') } | ForEach-Object {
        Set-Service -Name $_.Name -StartupType $_.StartType -ErrorAction SilentlyContinue; Write-Host "service $($_.Name) -> $($_.StartType)"
    }
}
Write-Host 'Safe restore done. Appx: reinstall removed apps via Microsoft Store / winget (list in appx-before.json).'
