#!/bin/sh
# Run by yabai when a window or app closes, or the desktop changes (yabairc).
# If that left no window with the keyboard focus, focus the front one here
# instead of typing into nothing until the next click.
sleep 0.15 # macOS may still pick one itself
yabai -m query --windows --window >/dev/null 2>&1 && exit
yabai -m query --spaces --space | jq -e '."is-native-fullscreen"' >/dev/null && exit
window=$(yabai -m query --windows --space | jq -r 'first(.[] | select(
  .subrole == "AXStandardWindow" and (."is-minimized" or ."is-hidden" | not))) | .id')
[ -n "$window" ] && yabai -m window --focus "$window"
