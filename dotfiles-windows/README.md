# dotfiles-windows

Windows port of the macOS dotfiles in the parent repo (`dotfiles-macos`).
Same look and muscle memory — Catppuccin Mocha, BSP tiling, `Alt`-driven
hotkeys, powerline prompt/tabs — rebuilt on native Windows tools.

| macOS (parent repo)        | Windows (this folder)              |
|----------------------------|------------------------------------|
| yabai (BSP tiling WM)      | komorebi + whkd                    |
| skhd                       | whkd (`config/whkd/whkdrc`)        |
| SketchyBar                 | YASB (`config/yasb/`)              |
| JankyBorders               | komorebi border (active/inactive)  |
| kitty                      | WezTerm (`config/wezterm/`)        |
| zsh + `.zshrc`             | PowerShell 7 profile               |
| starship (Mocha)           | same file + Windows symbol ``   |
| eza / bat / fd / fzf / delta / lazygit / zoxide / fastfetch | same tools via winget |
| Alfred                     | PowerToys Command Palette          |
| Ubersicht desktop widgets  | Rainmeter (`config/rainmeter/Mocha/`, `scripts/apply-rainmeter.ps1`) |
| `assets/wallpapers/`       | reused via `apply-wallpapers.ps1`  |

## Install

```powershell
# from this folder, in PowerShell 7 (pwsh)
Set-ExecutionPolicy -Scope Process Bypass
.\install.ps1                     # packages + configs + autostart
.\install.ps1 -SkipPackages       # configs only
.\install.ps1 -DebloatTier Safe   # + safe debloat preview/apply prompt chain
```

`install.ps1` is idempotent: winget packages are skipped when already
installed, every overwritten config is first copied to a timestamped
backup (`<file>.bak-yyyyMMdd-HHmmss`). It never runs the Aggressive
debloat tier and never disables FancyZones without asking (see below).

After install:

```powershell
komorebic check   # validate komorebi.json against the installed version
```

Then log out/in (autostart) or start manually:

```powershell
komorebic start --whkd --bar
yasb
```

## Keys — read this first (physical vs virtual)

PowerToys Keyboard Manager swaps **Left Alt <-> Left Ctrl** at the OS
level (verified live state). Every hotkey below, and every binding in
`whkdrc` / WezTerm / CmdPal, is written in **virtual** terms — what the
app receives *after* the swap:

| You press (physical) | App sees (virtual) | Example |
|----------------------|--------------------|---------|
| Left Alt             | Ctrl               | physical `Alt+1` = virtual `Ctrl+1` |
| Left Ctrl            | Alt                | physical `Ctrl+T` = virtual `Alt+T` |

Consequences:

- This README and `whkdrc` use **virtual** `alt` as the WM modifier.
  On the keyboard that is the **physical Ctrl** key. This is deliberate:
  it keeps the macOS `Cmd`-like thumb position and matches the existing
  CmdPal hotkey (stored `Ctrl+Space` virtual = physical `Alt+Space`).
- Do **not** "fix" CmdPal to `Alt+Space` — that would require pressing
  physical `Ctrl+Space`.
- Removing the KBM swap inverts every binding. The swap is load-bearing.
  See `config/powertoys/README.md`.

### Window management (virtual keys; whkd)

| Binding | Action |
|---------|--------|
| `alt+1..9,0` | Focus workspace 1..10 + leftmost window (`focus-first.ps1`) |
| `alt+shift+1..9,0` | Send window to workspace + follow |
| `alt+shift+p/n` | Send window to prev/next workspace + follow |
| `alt+j/k/l/;` | Focus west/south/north/east (`;` = skhd `0x29`/`ö`) |
| `alt+h` / `alt+'` | Focus first / last window (`'` = skhd `0x27`/`ä`) |
| `alt+space` | Toggle float |
| `alt+f` | Toggle monocle (≈ yabai zoom-parent) |
| `alt+shift+f` | Toggle maximise (≈ yabai zoom-fullscreen) |
| `alt+shift+j/k/l/;` | Move (warp) window directionally |
| `alt+shift+s` | Flip layout (≈ toggle split, approximate) |
| `alt+shift+x/y` | Flip layout horizontal / vertical (≈ mirror) |
| `shift+ctrl+j/k/l/;` | Stack window onto neighbour |
| `shift+ctrl+n/p` | Cycle stack next / previous |
| `ctrl+alt+j/;` | Resize horizontal decrease / increase |
| `ctrl+alt+k/l` | Resize vertical increase / decrease |
| `ctrl+alt+Right/Left` | Cycle workspace next/previous (three-finger swipe target) |
| `ctrl+alt+e` | Retile (≈ yabai balance, approximate) |
| `ctrl+alt+g` | Toggle gaps/padding (helper, approximate) |

Terminal (WezTerm, virtual `ctrl` = kitty `cmd` port):
`ctrl+1..0` switch tab, `ctrl+t` new tab, `ctrl+n` new window.

The bar's front-app pill shows the app **name** (like SketchyBar's
`front_app`), not the window title. Clicking it toggles to the title.

### Three-finger swipe = switch workspace

Windows has two different "desktop" systems. **Do not use Windows
virtual desktops** (Task View / `Win+Ctrl+arrows`): komorebi workspaces
replace them, exactly like yabai spaces replace macOS Spaces. Stay on
one Windows desktop and use the 10 komorebi workspaces. Extra Windows
desktops also get their own wallpaper, which is why they can look
background-less; close them in Task View (`Win+Tab`).

To make swipes cycle komorebi workspaces (the Mac behaviour), run:

```powershell
.\scripts\set-swipe-workspaces.ps1
```

The script opens Settings > Bluetooth & devices > Touchpad > Advanced
gestures and records these *Custom shortcuts* for both three- and
four-finger swipes:

| Gesture | Shortcut sent | komorebi action |
|---------|-----------------|-----------------|
| Swipe left | `Ctrl+Alt+Left` | Previous workspace |
| Swipe right | `Ctrl+Alt+Right` | Next workspace |

Windows has no documented registry setting for these custom-shortcut
gestures, so the script uses UI Automation. It pauses `whkd` while
recording (otherwise `whkd` consumes the same chord) and restarts it
afterwards. Do not pick the built-in *Switch desktops* action — that
switches Windows virtual desktops, not komorebi workspaces.

## Debloat — warning

`scripts/debloat.ps1` is **opt-in and preview-first**:

- Without `-Apply` it only prints planned actions and exits. It changes nothing.
- With `-Apply` it requires an elevated shell, tries to create a restore
  point first, exports every touched registry key / service / task /
  Appx list to `backup/<timestamp>/`, and logs each action.
- It never touches Defender, Windows Update, Firewall, BITS, CryptSvc,
  EventLog, Audio, DHCP or DNS services (hard denylist in the script).
- Tiers: `Safe` = reversible registry + task changes only.
  `Aggressive` adds explicit-Appx removal and 4 services
  (DiagTrack, dmwappushservice, WSearch, SysMain). Still no
  provisioned-image removal, so new users are unaffected.
- Reverse Safe changes with `scripts/unbloat.ps1`. Removed Appx apps
  reinstall from the Store / winget (noted by `unbloat.ps1`).

Do not run `-Tier Aggressive -Apply` until you have read the script and
confirmed OneDrive / printer / Game Bar expectations for this machine.

## Known gaps (honest)

- **Inactive opacity:** yabai `normal_window_opacity 0.8` has no komorebi
  equivalent. Inactive windows stay fully opaque; only the border
  (`#cdd6f4` active / `#1e1e2e` inactive) signals focus.
- **SVim:** the macOS SVim config has no Windows port here. Use your
  editor's own keymap; nothing in this folder replaces it.
- **Menus / apple menu items:** SketchyBar's apple/menus items are
  omitted. YASB shows workspaces, active app name (plain text, like
  `front_app`), media, CPU, memory, wifi, volume, battery and clock.
  The systray widget is defined but not in the bar (the native tray
  lives in the auto-hidden taskbar, like the holzBar shelf), and the
  weather widget needs a free OpenWeather API key in the YASB config.
- **Insertion point / `alt+s,v` new-window:** komorebi has no insertion
  concept; those skhd bindings are shipped commented-out in `whkdrc`.
- **Toggle-split / balance / gap-toggle** are approximations
  (`flip-layout` / `retile` / padding helpers), not yabai equivalents.
- **Taskbar autohide:** `install.ps1` attempts the `StuckRects3` byte
  edit and restarts Explorer; if the byte check fails it skips and
  prints the manual Settings step. Verify after install.
- **FancyZones:** must be off (komorebi replaces it). `install.ps1`
  only offers `scripts/disable-fancyzones.ps1` after a consent prompt;
  run it manually any time. PowerToys Run stays off; CmdPal stays on.
- Some YASB widget options and komorebi/whkd key spellings (`oem_1`,
  `oem_7`) should be confirmed with `komorebic check`, `whkd` debug
  output and the installed YASB wiki if a binding/widget misbehaves.
