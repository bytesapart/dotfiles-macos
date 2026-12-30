#!/bin/zsh
# Permission pass: macOS TCC gates cannot be flipped by a script, so this
# opens each exact Settings pane and waits for your click. Safe to re-run.
set -u
REPO="${0:A:h:h}"

say() { print -P "%F{magenta}==>%f $*"; }
ok() { print -P "%F{green}  ok:%f $*"; }
ask() { print -n "%F{yellow}  ?%f $1 [Enter when done] "; read -r _; }

ax_open() { open "x-apple.systempreferences:com.apple.preference.security?$1"; }

# 1. Accessibility: yabai (scripting addition) --------------------------------
say "1/5 Accessibility → yabai"
ax_open "Privacy_Accessibility"
ask "Toggle yabai ON (needs your password), then"
# Functional SA probe: space create/destroy is instant and silent without SA.
sa_ok() {
  local before after created
  before=$(yabai -m query --spaces 2>/dev/null | python3 -c 'import json,sys; print(len(json.load(sys.stdin)))' 2>/dev/null)
  [ -z "$before" ] && return 1
  yabai -m space --create >/dev/null 2>&1
  sleep 1
  after=$(yabai -m query --spaces 2>/dev/null | python3 -c 'import json,sys; print(len(json.load(sys.stdin)))' 2>/dev/null)
  [ "$after" = "$((before + 1))" ] || return 1
  created=$(yabai -m query --spaces | python3 -c 'import json,sys; print(max(s["index"] for s in json.load(sys.stdin)))')
  yabai -m space --destroy "$created" >/dev/null 2>&1
  return 0
}
if sa_ok; then
  ok "scripting addition live (space create/destroy works)"
else
  print "  loading SA (needs sudo)…"; sudo yabai --load-sa || true
  sa_ok && ok "scripting addition live" || print "  flip the yabai toggle and re-run me"
fi

# 2. Accessibility: skhd (hotkeys) ----------------------------------------------
say "2/5 Accessibility → skhd"
ax_open "Privacy_Accessibility"
ask "Toggle skhd (/opt/homebrew/bin/skhd) ON, then"
pgrep -x skhd >/dev/null && ok "skhd running" || { brew services start skhd; ok "skhd started"; }

# 3. SketchyVim needs a grant for the locally built binary, even after Homebrew.
say "3/5 Accessibility → SketchyVim"
if ! zsh "$REPO/scripts/sketchyvim.sh" --status 2>/dev/null; then
  if zsh "$REPO/scripts/sketchyvim.sh" --build; then
    ax_open "Privacy_Accessibility"
    ask "Enable svim-fixed (use + and Cmd+Shift+G with the path printed above), then"
    zsh "$REPO/scripts/sketchyvim.sh" || print "  Check the launch error above and rerun scripts/sketchyvim.sh"
  fi
fi

# 4. Accessibility: Bartender (menu bar manager) --------------------------------
say "4/5 Accessibility → Bartender 7"
ax_open "Privacy_Accessibility"
ask "Toggle Bartender 7 ON, then"
pgrep -x "Bartender 7" >/dev/null || open -a "Bartender 7"

# 5. Screen Recording: Bartender (needed to see and move menu bar items) ----------
say "5/5 Screen Recording → Bartender 7"
ax_open "Privacy_ScreenCapture"
ask "Toggle Bartender 7 ON, then"

# 6. Login Items ------------------------------------------------------------------
say "Login items"
osascript -e 'tell application "System Events" to get the name of every login item' 2>/dev/null | tr ',' '\n' | grep -q "Bartender 7" \
  && ok "Bartender 7 starts at login" || print "  add /Applications/Bartender 7.app in Settings → General → Login Items"

# 7. One-time GUI finishes ----------------------------------------------------------
say "Three one-time GUI finishes (cannot be scripted):"
print "  a) Wallpaper rotation: Settings → Wallpaper → Add Photo… → Choose Folder… →"
print "     $HOME/Pictures/Wallpapers/Mocha → Shuffle, Every 30 Minutes, Randomly, Show on all Spaces."
print "  b) Bartender: icons that appear later land in its hidden section; re-run"
print "     zsh $REPO/scripts/bartender.sh after installing apps to sweep the rest."
print "  c) Log out and back in once so the menu bar settings (auto-hide, spacing) reach every app."

say "Permission pass complete."
