# dotfiles-macos

A macOS tiling desktop and terminal setup, forked from
[FelixKratz/dotfiles](https://github.com/FelixKratz/dotfiles) and retuned for
**macOS 27 (Golden Gate) on Apple Silicon**, with a
[Catppuccin Mocha](https://github.com/catppuccin/catppuccin) theme throughout.

Components: [yabai](https://github.com/asmvik/yabai) (tiling WM),
[skhd](https://github.com/asmvik/skhd) (hotkeys),
[SketchyBar](https://github.com/FelixKratz/SketchyBar) (bar, SbarLua config),
[JankyBorders](https://github.com/FelixKratz/JankyBorders),
[kitty](https://sw.kovidgoyal.net/kitty/) + zsh +
[starship](https://starship.rs/) (terminal).

![kitty with powerline tab bar and prompt, eza listing and bat syntax highlighting in Catppuccin Mocha](assets/terminal.png)

## What differs from upstream

* **Working yabai on macOS 27.** Upstream yabai v7.1.25 has no macOS 27
  support in its scripting addition (`verify_os_version` caps at 26), so
  space operations (`yabai -m space --focus` etc.) silently do nothing.
  This fork carries a patch and an installer that fix it — see
  [macOS 27 yabai](#macos-27-yabai) below.
* **Install script pruned** to what this setup actually uses (no MacTeX,
  no conda/miniforge section, no WireGuard/Vimari App Store apps).
* **Catppuccin Mocha everywhere:** kitty, SketchyBar, borders, starship,
  eza, bat, fzf and delta.
* **Powerline prompt and tabs:** starship renders the left prompt as
  colored powerline segments; kitty tabs are rounded powerline pills.
* **Space hotkeys for 10 spaces** (`alt-1..9,0`), focusing the leftmost
  window after switching, and window moves (`shift+alt-N`) that follow
  the moved window. See [Keybindings](#keybindings).
* **Prettier CLI defaults:** `ls`→eza, `cat`→bat, Ctrl-T/Ctrl-R via
  fzf+fd, git diffs via delta, zoxide, fastfetch greeting. See
  [Terminal](#terminal).

## Requirements

* Apple Silicon Mac on macOS 27 (the yabai patch is 27-specific; on
  macOS ≤ 26 just use stock yabai from brew and skip that section).
* SIP partially disabled for yabai's scripting addition (see below) —
  without it, space switching by hotkey will not work.
* [Homebrew](https://brew.sh), Xcode command line tools.

## Install

**Read `.install.sh` before running it** — it installs packages *and*
changes many macOS `defaults`. Back up your existing dotfiles first.

```bash
# 1. clone as a bare repo (dotfiles live directly in $HOME)
git clone --bare https://github.com/bytesapart/dotfiles-macos.git $HOME/dotfiles
git --git-dir=$HOME/dotfiles --work-tree=$HOME checkout master   # overwrites existing files!

# 2. packages, fonts, macOS defaults, services
zsh $HOME/.install.sh
```

The everyday alias for managing the bare repo afterwards (already in
`.zshrc` upstream-style) is:

```bash
alias cfg="git --git-dir=$HOME/dotfiles/ --work-tree=$HOME"
```

### SketchyVim

SketchyVim 1.0.11 leaves exited shell processes behind whenever the mode
or command line changes. Enough of these can stop macOS from starting new
processes. The installer builds [the upstream fix](https://github.com/FelixKratz/SketchyVim/commit/6d55a117820395abc07784c9cafd7229f12b1db1)
locally with the Xcode command line tools. It keeps the same binary across
reruns so your Accessibility permission stays attached to it.

To update just SketchyVim, run `zsh scripts/sketchyvim.sh` from the repo.
If macOS prompts you, open **System Settings → Privacy & Security →
Accessibility** and enable `svim-fixed`. To add it manually, click **+**,
press **⌘⇧G** and enter `~/Applications/SketchyVim-6d55a11/svim-fixed`.
Rerun the command after granting access. Verify with
`zsh scripts/sketchyvim.sh --status`.

The script updates an existing Homebrew user agent in place or creates
`local.sketchyvim` on a fresh Mac. A failed launch restores the previous
configuration. Use `zsh scripts/sketchyvim.sh --restore` to switch back to
Homebrew or remove the standalone agent. A Homebrew service restart can
restore the released binary. If that happens, rerun the installer.

### SIP setup for yabai (one-time, manual)

1. Reboot into Recovery (hold power → Options), open Terminal:
   ```bash
   csrutil enable --without fs --without debug --without nvram
   ```
2. Reboot, then in a normal terminal:
   ```bash
   sudo nvram boot-args=-arm64e_preview_abi
   ```
3. Reboot again. Verify with `csrutil status` (Filesystem / Debugging /
   NVRAM protections disabled).
4. Grant **Accessibility** to `yabai`, `skhd` and `sketchybar` under
   System Settings → Privacy & Security → Accessibility, and
   **Screen Recording** to `yabai` (needed for window opacity/animations).

## macOS 27 yabai

Root cause: the scripting-addition payload in upstream yabai rejects
`majorVersion == 27` and exits before locating any Dock functions, and
several Dock byte signatures moved in macOS 27's Dock. Tracked upstream
in [asmvik/yabai#2800](https://github.com/asmvik/yabai/issues/2800),
[#2802](https://github.com/asmvik/yabai/issues/2802) and
[#2832](https://github.com/asmvik/yabai/issues/2832); not fixed in any
release as of writing. macOS 27.2 moved the Dock signatures again and made
the Dock a fat binary (`arm64e` + `arm64e.x1`); the current patch covers
both slices and is verified on 27.2.1 (26B131).

This fork ships:

| File | Purpose |
| :--- | :--- |
| `yabai-macos27.patch` | The [#2832](https://github.com/asmvik/yabai/issues/2832) patch series for macOS 27.x (on upstream master `b96339d`), plus a relaxed payload-attribute check so `--load-sa` exits 0 |
| `yabai_verify_offsets.py` | Checks the patch's 4 Dock signatures against your Dock binary (run per arm64e slice) |
| `install_yabai_macos27.sh` | Verify → sign identity → build → install → sudoers → load SA |

`.install.sh` runs `install_yabai_macos27.sh` automatically on macOS 27.
Standalone use (e.g. after a macOS point update):

```bash
$HOME/install_yabai_macos27.sh
```

It refuses to proceed if any Dock signature no longer matches (a
`CHANGED` result from the verifier means offsets must be re-derived for
that macOS build). The patched binary is signed with a local self-signed
`yabai-cert` so the Accessibility grant survives rebuilds, installed to
`$(brew --prefix)/bin/yabai`, and the brew formula is pinned so
`brew upgrade` cannot clobber it. Rollback to stock yabai:

```bash
brew unpin yabai && brew link --overwrite yabai
```

Once upstream ships official macOS 27 support: unpin, `brew upgrade
yabai`, refresh `/private/etc/sudoers.d/yabai` with the new binary's
SHA-256, and this section becomes unnecessary.

### Other macOS 27 gotchas

* **SketchyBar ignores clicks.** macOS 27 draws the native menu bar as a
  single `MenuBarAgent` window (layer 25, full width, ~33 pt tall) that
  stays in place even while auto-hidden, above SketchyBar's default
  level. `bar.lua` sets `topmost = "on"` so the bar sits above it and
  receives clicks. The native bar auto-hides (`_HIHideMenuBar` true), so
  only SketchyBar shows. The catch: macOS 27 only opens status item menus
  from the menu bar itself, so a hidden item picked in the Bartender Bar
  can need a second click. `topmost` would also bury the native menu bar, so the
  `menubar_reveal` helper (`helpers/event_providers/menubar_reveal`)
  hides SketchyBar while the cursor touches the top edge and shows it
  again once the cursor is below the native bar. It also drops SketchyBar
  below Bartender while the cursor is on the notch (or inside the notch
  panel it opens), so Bartender's notch bar draws on top.
* **`sudo yabai --load-sa` fails in kitty** with *"not allowed to set the
  following environment variables: TERMINFO"*. kitty's shell integration
  rewrites `sudo cmd` as `sudo TERMINFO=… cmd`, which a NOPASSWD sudoers
  rule without `SETENV` rejects. `kitty.conf` sets
  `shell_integration enabled no-sudo`.
* **`<<` in the native menu bar** is macOS 27's built-in overflow
  button. There is no setting to turn it off; it only appears when the
  status items don't fit. `scripts/bartender.sh` moves every icon
  (system ones included; sketchybar already shows Wi-Fi/battery/clock)
  and every new one into Bartender's hidden section, so the bar never
  overflows and Bartender's `…` is the only expander. That `…` is also a
  SketchyBar item (`items/bartender.lua`, right of the date) that runs
  `toggle bartender`, so the native bar can stay hidden; the Bartender
  Bar closes when the cursor leaves it, on picking an item, or on `…` again. Keep Bartender's own
  menu bar item enabled, or the AppleScript toggle does nothing.
* **Hotkeys die after a few days of uptime** with *"failed to connect to
  socket"*, or `yabai -m space --focus` succeeds but nothing switches: macOS
  deletes `/tmp` files untouched for 3 days, including yabai's sockets.
  `yabairc` keeps them fresh. If `/tmp/yabai_$USER.socket` is already gone,
  run `yabai --restart-service`; if `/tmp/yabai-sa_$USER.socket` is (it
  belongs to the scripting addition in the Dock), run `killall Dock`.
* **Transparent native menu bar:** turned opaque via
  `defaults write -g SLSMenuBarUseBlurredAppearance -bool true` (System
  Settings → Menu Bar → Show menu bar background).

## Keybindings

All in `.config/skhd/skhdrc` (left `Option` is the main modifier; `ö`/`ä`
positions below assume the upstream German-keyboard layout of this
config — the bindings use raw keycodes `0x29`/`0x27`, i.e. the keys right
of `l` and `p` on US layouts):

| Keys | Action |
| :--- | :--- |
| `alt - 1..9, 0` | Switch to space 1–10 (current display), focus its leftmost window |
| `alt - [` / `]` | Previous / next desktop in use (also: scroll over the desktops in the bar) |
| `alt - tab` | Back to the last desktop; left alone in remote-desktop apps |
| `shift + alt - 1..9, 0` | Move focused window to space 1–10, follow it, keep it focused |
| `shift + alt - p / n` | Move window to prev/next space and follow |
| `alt - j / k / l / ö` | Focus window west/south/north/east (else display) |
| `shift + alt - j / k / l / ö` | Warp window in that direction |
| `alt - h / ä` | Focus first/last window |
| `alt - f` / `shift + alt - f` | Zoom parent / zoom fullscreen |
| `alt - space` | Toggle float |
| `shift + ctrl - j/k/l/ö`, `n/p` | Stack onto neighbor / cycle stack |
| `ctrl + alt - j/k/l/ö`, `e`, `g` | Resize, balance, toggle gaps |
| `shift + alt - space` | Toggle SketchyBar |
| `alt - /` | List of all shortcuts (also: right-click the Apple logo) |

Clicking a space in SketchyBar focuses it; right-click removes it if it is
empty.
Closing the focused window hands the keyboard to the next one on the desktop
(`.config/yabai/refocus.sh`), so there is no need to click first.

Phones in a window (iOS Simulator, Android emulator, iPhone Mirroring) and Stickies
float instead of being tiled. Picture-in-picture videos float above everything, on
every desktop. Add more apps to the rules in `.config/yabai/yabairc`.

## Bar

`.config/sketchybar/` (SbarLua). Everything stays clear of the notch.

* **Desktops:** only the ones with windows, plus the current one (mauve).
  `alt - N` still reaches the empty ones. With many open, each shows fewer
  app icons, then only its number. Full-screen apps get a desktop too.
* **App icons** come from
  [sketchybar-app-font](https://github.com/kvndrsslr/sketchybar-app-font).
  `helpers/icon_map.lua` is its unmodified list; add missing apps in
  `helpers/app_icons.lua`. Update the font (URL in `.install.sh`) and the
  list together.
* **Popups:** click a widget for details, click again or move away to close.
  The date opens a month calendar with arrows to change month (a click on a
  day opens Calendar). Right-click on the date, weather, battery, volume, CPU,
  memory or disk opens the matching app or settings.
* **Disk** shows the free space. Its icon becomes a red arrow when that shrinks so
  fast that the disk would be full within the hour. The popup has the last ten minutes.
* **Memory** is colored by macOS's memory pressure, not by how full it is.
* **Game Mode:** a full-screen game (also Shadow PC, GeForce NOW) makes macOS slow
  down everything else. The helper `stay_responsive` exempts the bar, yabai, skhd
  and borders, so clicks and shortcuts stay quick.
* **CPU and memory popups** list the five apps that use most of it (100% is one
  core; memory includes what is swapped out). Helper processes count towards
  their app.
* **Disk:** free space, orange below 30 GB and red below 10 GB. Finder shows
  more, since it counts space macOS could still clear.
* **Shortcuts:** right-click the Apple logo or press `alt - /`
  (`items/shortcuts.lua`; keep it in step with `.config/skhd/skhdrc`).
* **Music:** the cover of what Spotify or Music plays takes the place of the
  weather. Click it for the song and controls, right-click to pause.
* **Weather** comes from [wttr.in](https://wttr.in), located by IP address.

## Terminal

kitty + zsh + starship, everything in Catppuccin Mocha:

* **Prompt** (`.config/starship.toml`): left-side powerline —
  `[OS] [directory] [git branch/commit/status/metrics] [languages]
  [docker/kubernetes] [duration · exit code · clock]`, then `❯` on the
  next line. Languages show without their version: asking every compiler
  for it made each prompt wait.
* **Tab bar** (`.config/kitty/kitty.conf`): rounded powerline pills,
  mauve active tab, margins and title fade. Shell integration is on
  except its `sudo` wrapper (see macOS 27 gotchas). A command
  that ran for 20 s or more sends a notification when it ends while you are
  in another window.
* **Prettier commands** (`.zshrc`): `ls`/`ll`/`la`/`lt`/`tree` are
  [eza](https://eza.rocks) with icons and git status, `cat` is
  [bat](https://github.com/sharkdp/bat) (syntax highlighting, theme in
  `.config/bat`), Ctrl-T/Ctrl-R/Alt-C run [fzf](https://github.com/junegunn/fzf)
  over [fd](https://github.com/sharkdp/fd), `cd <name>` jumps with
  [zoxide](https://github.com/ajeetdsouza/zoxide), completions are
  colored via [vivid](https://github.com/sharkdp/vivid), and new
  terminals greet with `fastfetch`.
* **Git diffs** page through [delta](https://dandavison.github.io/delta/)
  with the Catppuccin Mocha bat syntax theme (`.install.sh` sets the
  `git config` values; `n`/`N` jump between files in a diff). It also
  makes a plain `git push` work on new branches, forgets branches deleted on
  the remote and lists the latest branches first. Man pages
  render through bat too, and the fzf pickers preview files with bat
  and directories with eza.
* **TUIs too:** helix uses its built-in `catppuccin_mocha` theme, btop
  and lazygit (diffs through delta) use their Catppuccin ports (vendored under
  `.config/btop/themes/` and `.config/lazygit/`), and fastfetch uses
  the compact config in `.config/fastfetch/`.
* **Editing:** zsh-autosuggestions (ghost text, `→` accepts) and
  fast-syntax-highlighting are loaded; history is shared across shells,
  and `↑`/`↓` search it for what is already typed. Tab completes the
  options of Homebrew tools too (gh, fd, rg, bat, eza, ...) and shows the
  matches in a searchable [fzf-tab](https://github.com/Aloxaf/fzf-tab) list,
  with a preview of files and directories.
* **Fast start:** `.zshrc` saves the setup code of starship, zoxide, fzf
  and vivid in `~/.cache/zsh` and refreshes it when a tool is upgraded.
  Delete that folder to start over.
* Themes live at `.config/eza/theme.yml` and
  `.config/bat/themes/Catppuccin Mocha.tmTheme` (run `bat cache --build`
  after checkout). `tldr <cmd>` (tealdeer) gives short man pages.

After `cd` the shell shows what is in the new directory, at most a dozen lines
(`CD_LISTING=0` in `.zshrc` turns that off).

Shells without a prompt that read `.zshrc`, such as those of Claude Code, only get
the paths and settings at its top: there `cd`, `cat`, `stat` and `log` are the
standard ones.

## Repository layout

| Path | Contents |
| :--- | :--- |
| `.install.sh` | Full setup: brew, defaults, fonts, services |
| `.config/yabai/`, `.config/skhd/` | Window manager + hotkeys |
| `.config/sketchybar/` | Bar (SbarLua; colors in `colors.lua`) |
| `.config/borders/`, `.config/svim/` | Window borders, SketchyVim |
| `.config/kitty/`, `.config/starship.toml`, `.zshrc` | Terminal + prompt + shell |
| `.config/eza/`, `.config/bat/` | CLI themes |
| `.config/helix/`, `.config/nvim` (via SVim), `.tmux.conf` | Editors |
| `.config/btop/themes/`, `.config/lazygit/`, `.config/fastfetch/` | TUI themes/config (btop, lazygit, fastfetch) |
| `yabai-macos27.patch`, `install_yabai_macos27.sh`, `yabai_verify_offsets.py` | macOS 27 yabai fix |
| `install_sketchybar.sh` | Upstream SketchyBar-only installer |
| `scripts/sketchyvim.sh` | Build and activate the pinned SketchyVim fix, check status or roll back |
| `scripts/setup.sh` | One-script rice: Brewfile delta, yabai27, services, widgets, wallpapers, Bartender |
| `scripts/Brewfile` | Rice package delta (`brew bundle`) |
| `scripts/permissions.sh` | Guided TCC pass (called by setup.sh; safe to re-run) |
| `scripts/disable-startup-bloat.sh` | Stops Adobe CC/Acrobat, CleanMyMac, Logitech G HUB, updaters, Quest launcher, JetBrains Toolbox, Notion/Steam login items from starting at login; skips anything not installed. `--dry-run`, `--undo` |
| `assets/wallpapers/` (133) | Catppuccin-Mocha rotation set → `~/Pictures/Wallpapers/Mocha/` |
| `scripts/bartender.sh` | Bartender 7 as the only menu bar manager: only its `…` stays in the bar, every icon (system ones too) lives in the Bartender Bar; so macOS never shows `<<`. Turns on the menu bar background. `BARTENDER_KEEP_SYSTEM=1` keeps Wi-Fi/battery/Control Centre/clock visible |

Before a commit, run `scripts/check.sh`. It takes a few seconds, changes nothing
on the Mac, and checks the syntax of every script, that the `alt - /` list matches
`skhdrc`, and what the bar shows (`scripts/tests/`).

## Reproduce this Mac

```sh
zsh .install.sh          # base: brew, fonts, defaults, services, configs
zsh scripts/setup.sh     # rice: packages, yabai27, widgets, wallpapers, Bartender, startup-bloat off + permission pass
```

`setup.sh` is idempotent. Three things cannot be scripted and need one
click each (the script opens the right pane and waits):

1. TCC flips in `scripts/permissions.sh` (Accessibility for yabai/skhd/SketchyVim/Bartender,
   Screen Recording for Bartender) — verified functionally where possible.
2. Wallpaper rotation: Settings → Wallpaper → Add Photo… → Choose Folder… →
   `~/Pictures/Wallpapers/Mocha`, Shuffle + Every 30 Minutes + Randomly +
   Show on all Spaces.
3. Log out/in once (menu bar settings take effect). Re-run
   `zsh scripts/bartender.sh` after installing new menu bar apps.

## Credits

Fork of [FelixKratz/dotfiles](https://github.com/FelixKratz/dotfiles)
(MIT, see `LICENSE`); built on yabai by
[asmvik](https://github.com/asmvik/yabai), the macOS 27 Dock offsets by
[AhsanFazal](https://github.com/asmvik/yabai/issues/2802), and the
[Catppuccin](https://github.com/catppuccin) palette. Screenshots of the
upstream setup: see the original repository.
