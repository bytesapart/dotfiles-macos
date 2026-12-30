#!/bin/sh
# macOS's Game Mode (a full-screen game, also Shadow PC and GeForce NOW) moves
# all other programs to background priority. On a busy Mac a click on a desktop
# or a shortcut then waits for seconds, and what was started in that time stays
# slow afterwards. Exempt the few small programs that must answer at once; this
# lasts until they end, so the bar and yabai run it when they start.
bar=$(pgrep -x sketchybar)
for pid in $bar ${bar:+$(pgrep -P "$bar" -x lua)} $(pgrep -P 1 -x 'yabai|skhd|borders'); do
  /usr/sbin/taskpolicy -B -p "$pid"
done
