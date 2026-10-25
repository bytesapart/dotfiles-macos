# apply-wallpapers.ps1 - copy shared wallpapers locally; slideshow is a Settings step.
$ErrorActionPreference = 'Stop'
$src = Join-Path $PSScriptRoot '..\..\assets\wallpapers'
$dst = Join-Path ([Environment]::GetFolderPath('MyPictures')) 'Wallpapers\Mocha'

if (-not (Test-Path $src)) { Write-Host "No wallpapers found at $src - skipped."; exit 0 }
New-Item -ItemType Directory -Force -Path $dst | Out-Null
Copy-Item "$src\*" $dst -Force
$count = (Get-ChildItem $dst -File).Count
Write-Host "Copied wallpapers to $dst ($count files)."

# Windows gives every virtual desktop its own wallpaper override; point them
# all at the same Mocha image so no desktop falls back to the stock one.
# (komorebi workspaces are the real spaces - see README; extra Windows
# desktops are best closed in Task View, this just keeps them pretty.)
$first = Get-ChildItem $dst -File | Select-Object -First 1 -ExpandProperty FullName
if ($first) {
    Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -Name Wallpaper -Value $first
    $desktops = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VirtualDesktops\Desktops'
    if (Test-Path $desktops) {
        Get-ChildItem $desktops | ForEach-Object { Set-ItemProperty -Path $_.PSPath -Name Wallpaper -Value $first }
        Write-Host "Wallpaper set on all Windows virtual desktops: $first"
    }
}
Write-Host ''
Write-Host 'Enable the slideshow (30 min):'
Write-Host '  Settings > Personalization > Background'
Write-Host '  Personalize your background: Slideshow'
Write-Host "  Choose a picture album: $dst"
Write-Host '  Change picture every: 30 minutes  |  Shuffle: On'
