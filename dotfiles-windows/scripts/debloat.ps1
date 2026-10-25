# debloat.ps1 - opt-in, preview-first Windows debloat.
# WITHOUT -Apply: prints planned actions only, exits 0, changes NOTHING.
# WITH -Apply: admin required, restore point + registry export first, logs every action.
param(
    [switch]$Apply,
    [ValidateSet('Safe','Aggressive')][string]$Tier = 'Safe',
    [switch]$ForceNoRestore
)
$ErrorActionPreference = 'Stop'

# Hard denylist - NEVER touched (script throws if a target intersects).
$DenyServices = @('wuauserv','UsoSvc','WinDefend','SecurityHealthService','mpssvc','BFE','BITS','CryptSvc','EventLog','Audiosrv','AudioEndpointBuilder','Dnscache','Dhcp','LanmanWorkstation','LanmanServer','WlanSvc','Wcmsvc','nsi','RpcSs','DcomLaunch')
$AggressiveServices = @('DiagTrack','dmwappushservice','WSearch','SysMain')
if ($AggressiveServices | Where-Object { $DenyServices -contains $_ }) { throw 'Target list intersects denylist - refusing.' }

$SafeReg = @(
    @{Path='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name='ContentDeliveryAllowed'; Value=0},
    @{Path='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name='SilentInstalledAppsEnabled'; Value=0},
    @{Path='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name='PreInstalledAppsEnabled'; Value=0},
    @{Path='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name='OemPreInstalledAppsEnabled'; Value=0},
    @{Path='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name='SoftLandingEnabled'; Value=0},
    @{Path='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name='SystemPaneSuggestionsEnabled'; Value=0},
    @{Path='HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Name='RotatingLockScreenEnabled'; Value=0},
    @{Path='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name='TaskbarMn'; Value=0},
    @{Path='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name='TaskbarDa'; Value=0},
    @{Path='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name='ShowCopilotButton'; Value=0},
    @{Path='HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'; Name='SearchboxTaskbarMode'; Value=0},
    @{Path='HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'; Name='AppCaptureEnabled'; Value=0}
)
$SafeTasks = @('Consolidator','UsbCeip','Microsoft Compatibility Appraiser','SustainabilityTelemetry')
# Explicit allowlist only; Store/Defender/security packages are never listed.
$AggressiveAppx = @('Microsoft.BingNews','Microsoft.BingWeather','Microsoft.MicrosoftSolitaireCollection','Microsoft.WindowsFeedbackHub','Microsoft.MicrosoftOfficeHub','Clipchamp.Clipchamp','MicrosoftTeams','Microsoft.Windows.DevHome','Microsoft.Copilot','Microsoft.BingSearch','Microsoft.Edge.GameAssist','Microsoft.ZuneMusic')

if (-not $Apply) {
    Write-Host "=== DRY-RUN (Tier=$Tier) - no changes will be made ==="
    $SafeReg | ForEach-Object { Write-Host "[plan] reg $($_.Path) $($_.Name)=$($_.Value)" }
    $SafeTasks | ForEach-Object { Write-Host "[plan] disable scheduled task matching '$_'" }
    if ($Tier -eq 'Aggressive') {
        $AggressiveAppx | ForEach-Object { Write-Host "[plan] Remove-AppxPackage (current user) $_ if present" }
        $AggressiveServices | ForEach-Object { Write-Host "[plan] service $_ -> Manual/Disabled + stop" }
    }
    Write-Host 'Re-run elevated with -Apply to execute.'
    exit 0
}

# --- Apply path ---
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Write-Host 'ERROR: -Apply requires an elevated shell. Right-click > Run as administrator.'; exit 1 }

$stamp = Get-Date -Format yyyyMMdd-HHmmss
$backupDir = Join-Path $env:USERPROFILE ".dotfiles-windows-backup\$stamp"
New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
$log = Join-Path $backupDir 'debloat.log'
function Log($m) { $line = "[$(Get-Date -Format s)] $m"; Write-Host $line; Add-Content $log $line }

try { Enable-ComputerRestore -Drive 'C:\' -ErrorAction Stop } catch { Log "Enable-ComputerRestore: $($_.Exception.Message)" }
try { Checkpoint-Computer -Description "debloat-$stamp" -RestorePointType MODIFY_SETTINGS -ErrorAction Stop; Log 'Restore point created.' }
catch {
    Log "Restore point FAILED: $($_.Exception.Message)"
    if (-not $ForceNoRestore) { Log 'Aborting. Re-run with -ForceNoRestore only if you accept no restore point.'; exit 1 }
    Log 'Continuing without restore point (-ForceNoRestore).'
}

# Export affected keys + inventories BEFORE changing anything.
$SafeReg.Path | Sort-Object -Unique | ForEach-Object {
    $regPath = $_.Replace('HKCU:\','HKEY_CURRENT_USER\').Replace('HKLM:\','HKEY_LOCAL_MACHINE\')
    $safe = ($regPath -replace '[\\:]','_') + '.reg'
    & reg.exe export $regPath (Join-Path $backupDir $safe) /y 2>$null | Out-Null
}
Get-AppxPackage | Select-Object Name,PackageFullName,Version | ConvertTo-Json | Set-Content (Join-Path $backupDir 'appx-before.json')
Get-Service | Select-Object Name,StartType,Status | Export-Csv (Join-Path $backupDir 'services-before.csv') -NoTypeInformation
Get-ScheduledTask | Select-Object TaskName,TaskPath,State | Export-Csv (Join-Path $backupDir 'tasks-before.csv') -NoTypeInformation
Log "Backups in $backupDir"

foreach ($r in $SafeReg) {
    try {
        if (-not (Test-Path $r.Path)) { New-Item -Path $r.Path -Force | Out-Null }
        Set-ItemProperty -Path $r.Path -Name $r.Name -Value $r.Value -Type DWord -ErrorAction Stop
        Log "reg $($r.Path) $($r.Name)=$($r.Value)"
    } catch { Log "WARN reg $($r.Name) skipped: $($_.Exception.Message)" }
}
foreach ($t in $SafeTasks) {
    Get-ScheduledTask -TaskName "*$t*" -ErrorAction SilentlyContinue | ForEach-Object {
        try { Disable-ScheduledTask -TaskName $_.TaskName -TaskPath $_.TaskPath -ErrorAction Stop | Out-Null; Log "task disabled $($_.TaskPath)$($_.TaskName)" }
        catch { Log "WARN task $($_.TaskName) skipped: $($_.Exception.Message)" }
    }
}
if ($Tier -eq 'Aggressive') {
    foreach ($pkg in $AggressiveAppx) {
        Get-AppxPackage -Name $pkg -ErrorAction SilentlyContinue | ForEach-Object {
            try { Log "appx remove $($_.PackageFullName)"; Remove-AppxPackage -Package $_.PackageFullName -ErrorAction Stop }
            catch { Log "WARN appx $($_.Name) skipped: $($_.Exception.Message)" }
        }
    }
    foreach ($svc in $AggressiveServices) {
        $start = if ($svc -in @('WSearch','SysMain')) { 'Manual' } else { 'Disabled' }
        try { Set-Service -Name $svc -StartupType $start -ErrorAction Stop; Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue; Log "service $svc -> $start" }
        catch { Log "WARN service $svc skipped: $($_.Exception.Message)" }
    }
}
Log "Done (Tier=$Tier). Undo Safe changes with unbloat.ps1."
