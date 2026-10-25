# PowerToys

Verified live state (read-only check; re-verify after any PowerToys update):

- `settings.json` (`%LOCALAPPDATA%\Microsoft\PowerToys\settings.json`): `FancyZones=true`, `PowerToys Run=false`, `CmdPal=true`, `Keyboard Manager=true`.
- Keyboard Manager (`Keyboard Manager\default.json`): `remapKeys.inProcess = [164->162, 162->164]` — **Left Alt <-> Left Ctrl swap**.
- CmdPal (`Packages\Microsoft.CommandPalette_...\LocalState\settings.json`): hotkey `Ctrl+Space` **virtual** (code 32) = **physical Alt+Space**.

## Physical vs virtual

KBM remaps in-process *before* hotkey matching. Author every binding
(whkd, WezTerm, YASB) in virtual terms; press the swapped physical key.
Want physical `Alt+X` -> write `ctrl+x`. Want physical `Ctrl+X` -> write
`alt+x`. Do not "fix" CmdPal to `Alt+Space`.

## Policy for this setup

- **FancyZones: OFF** — komorebi replaces it. Use `scripts/disable-fancyzones.ps1` (backs up, stops PowerToys, flips only `enabled.FancyZones`, restarts, verifies KBM/CmdPal/Run unchanged).
- **PowerToys Run: stays OFF** — CmdPal is the launcher. Do not enable both.
- **Keyboard Manager swap: load-bearing.** Removing it inverts every binding in this folder.

## Backup / restore

```powershell
# backup
$ts = Get-Date -Format yyyyMMdd-HHmmss
Copy-Item "$env:LOCALAPPDATA\Microsoft\PowerToys" ".\backup\powertoys-$ts" -Recurse

# restore (PowerToys closed, then restart it)
Stop-Process -Name PowerToys -Force -ErrorAction SilentlyContinue
Copy-Item ".\backup\powertoys-<ts>\*" "$env:LOCALAPPDATA\Microsoft\PowerToys" -Recurse -Force
Start-Process "$env:LOCALAPPDATA\PowerToys\PowerToys.exe"
```

CmdPal settings live outside that folder (package LocalState) — back them
up separately from Settings > Apps > Command Palette if you customise it.
