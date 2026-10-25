# install.ps1 - idempotent Windows installer (mirrors macOS .install.sh + scripts/setup.sh).
#Requires -Version 7
param(
    [switch]$SkipPackages,
    [switch]$Force,
    [ValidateSet('None','Safe','Aggressive')][string]$DebloatTier = 'None'
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
function Say($m) { Write-Host "==> $m" }
function Skip($m) { Write-Host "skip: $m" }

# --- 1. Packages (verify IDs at runtime; warn, never hard-fail) ---
$Packages = @(
    @{Id='LGUG2Z.komorebi'; Name='komorebi'},
    @{Id='LGUG2Z.whkd'; Name='whkd'},
    @{Id='AmN.yasb'; Name='YASB'},
    @{Id='Rainmeter.Rainmeter'; Name='Rainmeter (desktop widgets)'},
    @{Id='Microsoft.PowerShell'; Name='PowerShell 7'},
    @{Id='Starship.Starship'; Name='starship'},
    @{Id='eza-community.eza'; Name='eza'},
    @{Id='sharkdp.bat'; Name='bat'},
    @{Id='sharkdp.fd'; Name='fd'},
    @{Id='junegunn.fzf'; Name='fzf'},
    @{Id='ajeetdsouza.zoxide'; Name='zoxide'},
    @{Id='dandavison.delta'; Name='delta'},
    @{Id='JesseDuffield.lazygit'; Name='lazygit'},
    @{Id='Fastfetch-cli.Fastfetch'; Name='fastfetch'},
    @{Id='DEVCOM.JetBrainsMonoNerdFont'; Name='JetBrainsMono Nerd Font'}
)
function Install-Winget([string]$Id) {
    $installed = winget list --id $Id --exact 2>$null | Select-String -SimpleMatch $Id
    if ($installed) { Skip "$Id already installed"; return }
    Say "winget install $Id"
    winget install --id $Id --exact --silent --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Install failed for $Id. Find the current ID with: winget search $($Id.Split('.')[-1])"
    }
}
if (-not $SkipPackages) {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) { Write-Warning 'winget not found - install App Installer from the Store, then re-run.' }
    else { $Packages | ForEach-Object { Install-Winget $_.Id } }
} else { Skip 'packages (-SkipPackages)' }

# --- 2. Copy configs (timestamped backup before any overwrite) ---
function Copy-Config([string]$Src, [string]$Dst) {
    if (-not (Test-Path $Src)) { Skip "missing source $Src"; return }
    $dir = Split-Path $Dst -Parent
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    if (Test-Path $Dst) {
        $bak = "$Dst.bak-$(Get-Date -Format yyyyMMdd-HHmmss)"
        Copy-Item $Dst $bak -Force; Say "backup $Dst -> $bak"
    }
    Copy-Item $Src $Dst -Force; Say "copy $Src -> $Dst"
}
$root = $PSScriptRoot
Copy-Config "$root\config\komorebi\komorebi.json"     "$env:USERPROFILE\.config\komorebi\komorebi.json"
Copy-Config "$root\config\komorebi\applications.json" "$env:USERPROFILE\.config\komorebi\applications.json"
# whkd + komorebic look for ~/.config/whkdrc (a file, not a folder) and
# komorebi.json under $KOMOREBI_CONFIG_HOME (verified with komorebi 0.1.41).
Copy-Config "$root\config\whkd\whkdrc"               "$env:USERPROFILE\.config\whkdrc"
[System.Environment]::SetEnvironmentVariable('KOMOREBI_CONFIG_HOME', "$env:USERPROFILE\.config\komorebi", 'User')
$env:KOMOREBI_CONFIG_HOME = "$env:USERPROFILE\.config\komorebi"
Say 'KOMOREBI_CONFIG_HOME set (User)'
Copy-Config "$root\scripts\focus-first.ps1"          "$env:USERPROFILE\.config\komorebi\focus-first.ps1"
Copy-Config "$root\config\yasb\config.yaml"          "$env:USERPROFILE\.config\yasb\config.yaml"
Copy-Config "$root\config\yasb\styles.css"           "$env:USERPROFILE\.config\yasb\styles.css"
Copy-Config "$root\config\wezterm\wezterm.lua"       "$env:USERPROFILE\.config\wezterm\wezterm.lua"
# Rainmeter desktop widgets (port of .config/ubersicht/mocha-*): skins live in
# Documents\Rainmeter\Skins; activation + positions are in scripts/apply-rainmeter.ps1.
if (Test-Path "$root\config\rainmeter\Mocha") {
    $skins = "$env:USERPROFILE\Documents\Rainmeter\Skins\Mocha"
    New-Item -ItemType Directory -Force -Path $skins | Out-Null
    Copy-Item "$root\config\rainmeter\Mocha\*" $skins -Recurse -Force
    Say "rainmeter skins copied -> $skins (run scripts\apply-rainmeter.ps1 to activate)"
}
Copy-Config "$root\config\starship.toml"             "$env:USERPROFILE\.config\starship.toml"
Copy-Config "$root\config\powershell\Microsoft.PowerShell_profile.ps1" "$HOME\Documents\PowerShell\Microsoft.PowerShell_profile.ps1"

# git delta (ported from .install.sh)
if (Get-Command git -ErrorAction SilentlyContinue) {
    git config --global core.pager delta
    git config --global interactive.diffFilter 'delta --color-only'
    git config --global delta.navigate true
    Say 'git delta configured'
}

# --- 3. Taskbar autohide (fragile StuckRects3 byte edit; skip on mismatch) ---
try {
    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StuckRects3'
    $val = (Get-ItemProperty -Path $key -Name Settings).Settings
    if ($val[8] -eq 2) {
        $val[8] = 3
        Set-ItemProperty -Path $key -Name Settings -Value $val
        Stop-Process -Name explorer -Force; Start-Sleep 2; Start-Process explorer
        Say 'taskbar autohide ON (StuckRects3[8] 2->3)'
    } elseif ($val[8] -eq 3) { Skip 'taskbar autohide already on' }
    else { Write-Warning "StuckRects3[8]=$($val[8]) unexpected - set manually: Settings > Personalization > Taskbar > Automatically hide the taskbar." }
} catch { Write-Warning "Taskbar autohide failed ($($_.Exception.Message)). Set it manually in Settings > Personalization > Taskbar." }

# Hide desktop icons (mac setup keeps the desktop empty; Rainmeter widgets sit there instead)
Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name HideIcons -Value 1 -Type DWord
Say 'desktop icons hidden (Explorer > Advanced > HideIcons=1; toggle via desktop right-click > View)'

# --- 4. Autostart: komorebi (with whkd) + yasb ---
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
Set-ItemProperty -Path $runKey -Name 'komorebi' -Value 'komorebic start --whkd'
Set-ItemProperty -Path $runKey -Name 'yasb' -Value 'yasb'
Say 'autostart registered (HKCU Run: komorebi --whkd, yasb)'

# --- 5. FancyZones: consent only, never silent ---
$fz = Join-Path $root 'scripts\disable-fancyzones.ps1'
if ($Force -or (Read-Host 'Disable PowerToys FancyZones now? (komorebi replaces it) [y/N]') -match '^[yY]') {
    & $fz -Apply
} else { Skip "FancyZones (run scripts\disable-fancyzones.ps1 -Apply when ready)" }

# --- 6. Optional debloat (delegates; still preview-first inside) ---
if ($DebloatTier -ne 'None') {
    Say "debloat tier $DebloatTier (preview first, then elevated -Apply)"
    & (Join-Path $root 'scripts\debloat.ps1') -Tier $DebloatTier
}

Say 'Done. Next: komorebic check, then log out/in for autostart.'
