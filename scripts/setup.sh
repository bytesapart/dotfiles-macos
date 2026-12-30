#!/bin/zsh
# One-script rice setup for a fresh Mac. Run AFTER .install.sh (it installs
# Homebrew, the base packages, fonts and checks out the configs):
#
#   zsh .install.sh
#   zsh scripts/setup.sh
#
# Idempotent: every step skips work that is already done. Steps that need a
# human (TCC permission flips, wallpaper folder registration, profile
# import) print exact instructions and, where possible, open the right
# Settings pane for you. See scripts/permissions.sh for the permission pass.
set -u
REPO="${0:A:h:h}"
cd "$REPO" || exit 1

say() { print -P "%F{magenta}==>%f $*"; }
skip() { print -P "%F{blue}  (skip)%f $*"; }

# 1. Packages ---------------------------------------------------------------
say "Installing rice packages (Brewfile)…"
brew bundle --file="$REPO/scripts/Brewfile" || {
  print "brew bundle failed; fix Homebrew, then re-run."; exit 1
}

# SbarLua (sketchybar lua API) + helper binaries
if [ ! -f /opt/homebrew/lib/lua/5.4/sketchybar.so ] && \
   [ ! -f /usr/local/lib/lua/5.4/sketchybar.so ]; then
  say "Installing SbarLua…"
  (git clone https://github.com/FelixKratz/SbarLua.git /tmp/SbarLua \
    && cd /tmp/SbarLua && make install && rm -rf /tmp/SbarLua)
else
  skip "SbarLua present"
fi
if [ -d "$HOME/.config/sketchybar/helpers" ]; then
  (cd "$HOME/.config/sketchybar/helpers" && make 2>/dev/null || true)
fi

# 2. yabai macOS-27 patch ----------------------------------------------------
if [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 27 ]; then
  say "Building patched yabai for macOS 27…"
  zsh "$REPO/install_yabai_macos27.sh"
else
  skip "macOS < 27, stock yabai is fine"
fi

# 3. Services ----------------------------------------------------------------
say "Starting services…"
brew services start skhd 2>/dev/null || true
yabai --start-service 2>/dev/null || true
brew services start sketchybar 2>/dev/null || true
brew services start borders 2>/dev/null || true

# 4. Ubersicht widgets --------------------------------------------------------
say "Installing Ubersicht widgets…"
WIDGETS_DIR="$HOME/Library/Application Support/Übersicht/widgets"
mkdir -p "$WIDGETS_DIR"
for w in "$REPO"/.config/ubersicht/*/; do
  mkdir -p "$WIDGETS_DIR/$(basename "$w")"
  cp "$w/index.jsx" "$WIDGETS_DIR/$(basename "$w")/index.jsx"
done
# Stock GettingStarted card draws a white box over the clock; drop it.
rm -f "$WIDGETS_DIR/GettingStarted.jsx"
open -a Übersicht 2>/dev/null || true

# 5. Wallpapers + screenshots --------------------------------------------------
say "Installing wallpaper rotation set…"
ROT="$HOME/Pictures/Wallpapers/Mocha"
mkdir -p "$ROT"
cp -n "$REPO"/assets/wallpapers/* "$ROT"/ 2>/dev/null || true
print "  $(ls "$ROT" | grep -v '^\.' | wc -l | tr -d ' ') images in $ROT"
mkdir -p "$HOME/Pictures/Screenshots"
defaults write com.apple.screencapture location -string "$HOME/Pictures/Screenshots"

# 6. Menu bar: Bartender 7 is the only manager --------------------------------
say "Configuring Bartender 7 (hide extras, no macOS '<<' overflow)…"
zsh "$REPO/scripts/bartender.sh"

# Native menu bar auto-hides so only sketchybar shows, same as .install.sh;
# touching the top edge reveals it (Apple and app menus) via menubar_reveal.
# defaults alone is not picked up live on macOS 27, System Events is.
defaults write NSGlobalDomain _HIHideMenuBar -bool true
osascript -e 'tell application "System Events" to set autohide menu bar of dock preferences to true'

# 7. Theme caches ---------------------------------------------------------------
say "Rebuilding theme caches…"
bat cache --build 2>/dev/null || true

# 8. Startup bloat ---------------------------------------------------------------
# Only touches apps that are installed; asks for sudo once for system daemons.
say "Disabling background bloat at login (scripts/disable-startup-bloat.sh)…"
zsh "$REPO/scripts/disable-startup-bloat.sh"

say "Setup done. Now the permission pass (needs your clicks):"
zsh "$REPO/scripts/permissions.sh"
