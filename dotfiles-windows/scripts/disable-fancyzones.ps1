# disable-fancyzones.ps1 - turn off FancyZones only (komorebi replaces it).
# Default: dry-run echo. Pass -Apply to change anything.
[CmdletBinding(SupportsShouldProcess)]
param([switch]$Apply)

$settingsPath = "$env:LOCALAPPDATA\Microsoft\PowerToys\settings.json"
if (-not (Test-Path $settingsPath)) { Write-Host "PowerToys settings not found: $settingsPath"; exit 1 }

if (-not $Apply) {
    Write-Host "[dry-run] Would back up $settingsPath, stop PowerToys, set enabled.FancyZones=false, restart + verify. Re-run with -Apply."
    exit 0
}
if (-not $PSCmdlet.ShouldProcess($settingsPath, 'Disable FancyZones')) { exit 0 }

$ts = Get-Date -Format yyyyMMdd-HHmmss
$backup = "$settingsPath.bak-$ts"
Copy-Item $settingsPath $backup -Force
Write-Host "Backup: $backup"

$exe = (Get-Process PowerToys -ErrorAction SilentlyContinue | Select-Object -First 1).Path
if (-not $exe) { $exe = "$env:LOCALAPPDATA\PowerToys\PowerToys.exe" }

Stop-Process -Name 'PowerToys','PowerToys.FancyZones','PowerToys.KeyboardManagerEngine' -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2

$json = Get-Content $settingsPath -Raw | ConvertFrom-Json
$json.enabled.FancyZones = $false   # ONLY this key
$json | ConvertTo-Json -Depth 10 | Set-Content $settingsPath -Encoding UTF8
Write-Host "Set enabled.FancyZones = false (all other keys preserved)."

if (Test-Path $exe) { Start-Process $exe; Start-Sleep -Seconds 5 }
$check = Get-Content $settingsPath -Raw | ConvertFrom-Json
Write-Host "Verify: FancyZones=$($check.enabled.FancyZones) Run=$($check.enabled.'PowerToys Run') CmdPal=$($check.enabled.CmdPal) KBM=$($check.enabled.'Keyboard Manager')"
if ($check.enabled.FancyZones -ne $false) { Write-Warning "FancyZones did not stay off - restore backup: $backup"; exit 1 }
