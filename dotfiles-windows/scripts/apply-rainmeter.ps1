# apply-rainmeter.ps1 - activate the Mocha desktop widgets (port of the
# macOS Ubersicht mocha-* set) at their mirrored positions.
# Idempotent: safe to re-run. Positions use percentages so they survive
# resolution/DPI changes. NOTE: use !Refresh per config after editing a
# skin - !RefreshAll does not always pick up file changes.
$exe = 'C:\Program Files\Rainmeter\Rainmeter.exe'
if (-not (Test-Path $exe)) { Write-Host 'Rainmeter not installed (winget install Rainmeter.Rainmeter).'; exit 1 }
if (-not (Get-Process Rainmeter -ErrorAction SilentlyContinue)) { Start-Process $exe; Start-Sleep 4 }

# config name, file, X, Y, anchorX, anchorY  (mirrors .config/ubersicht positions)
$skins = @(
    @('Mocha\Clock',  'Clock.ini',  '50%', '10%', '50%',  '0'),
    @('Mocha\System', 'System.ini', '50%', '30%', '50%',  '0'),
    @('Mocha\Stats',  'Stats.ini',  '1%',  '45%', '0',    '0'),
    @('Mocha\Panel',  'Panel.ini',  '99%', '12%', '100%', '0'),
    @('Mocha\Forex',  'Forex.ini',  '99%', '97%', '100%', '100%'),
    @('Mocha\Music',  'Music.ini',  '1%',  '97%', '0',    '100%')
)
foreach ($s in $skins) {
    & $exe '!ActivateConfig' $s[0] $s[1]; Start-Sleep -Milliseconds 500
    & $exe '!SetWindowPosition' $s[2] $s[3] $s[4] $s[5] $s[0]
    & $exe '!Refresh' $s[0]
}
# The stock illustro skins are white boxes that clash with the Mocha set.
$ini = "$env:APPDATA\Rainmeter\Rainmeter.ini"
if (Test-Path $ini) {
    foreach ($c in 'Clock','Disk','System','Welcome') { & $exe '!DeactivateConfig' "illustro\$c" "$c.ini" }
}
Write-Host 'Mocha widgets active: Clock, System, Stats, Panel, Forex, Music.'
Write-Host 'Music uses the NowPlaying measure; YASB media widget in the bar is the reliable now-playing display.'
