#!/bin/zsh
# Bartender 7 as the only menu bar manager (macOS 27 "Golden Gate" mode).
#
# macOS 27 collapses status icons that don't fit behind its own "<<"
# overflow button. Bartender only prevents that if it actually hides items,
# so this: shows Bartender's own "..." item and moves every other known icon
# (system ones too: Wi-Fi, battery, Control Centre, clock; sketchybar shows
# those) into Bartender's hidden section, sends new icons there too, and
# closes the Bartender Bar when the cursor leaves it or focus moves to another
# app, so "..." doesn't have to be clicked again (moving across the gaps
# between icons no longer closes it on Bartender 7 with the wider spacing).
# Set BARTENDER_KEEP_SYSTEM=1 to leave the system icons visible. Also turns on
# the native menu bar background (System Settings > Menu Bar), which is
# otherwise transparent and unreadable over the wallpaper.
#
# Safe to re-run. Your previous Bartender prefs are exported first to
# ~/Library/Preferences/bartender-prefs-backup-<date>.plist.
set -u
DOMAIN=com.surteesstudios.Bartender

defaults write NSGlobalDomain SLSMenuBarUseBlurredAppearance -bool true

if [[ ! -d "/Applications/Bartender 7.app" ]]; then
  print "Bartender 7 not installed (brew install --cask bartender); skipping its config."
  exit 0
fi

if pgrep -x "Bartender 7" >/dev/null; then
  osascript -e 'tell application "Bartender 7" to quit' >/dev/null 2>&1
  for _ in {1..20}; do pgrep -x "Bartender 7" >/dev/null || break; sleep 0.3; done
  # A running Bartender writes its own prefs back on quit, undoing this script.
  if pgrep -x "Bartender 7" >/dev/null; then
    print -u2 "Bartender 7 did not quit; quit it by hand, then re-run. Nothing changed."
    exit 1
  fi
fi

defaults export $DOMAIN "$HOME/Library/Preferences/bartender-prefs-backup-$(date +%Y%m%d-%H%M%S).plist" 2>/dev/null

tmpdir=$(mktemp -d -t bartender) || exit 1
trap 'rm -rf -- "$tmpdir"' EXIT
tmp="$tmpdir/prefs.plist"
defaults export $DOMAIN "$tmp" 2>/dev/null || plutil -create xml1 "$tmp"
if ! python3 -I - "$tmp" <<'PY'
import json, plistlib, sys
path = sys.argv[1]
with open(path, 'rb') as f:
    d = plistlib.load(f)

def j(key, default):
    v = d.get(key)
    try:
        return json.loads(v) if v else default
    except (TypeError, ValueError):
        return default

import os
keep = ({'plist:module:Battery', 'plist:module:BentoBox-0',
         'plist:module:Clock', 'plist:module:WiFi'}
        if os.environ.get('BARTENDER_KEEP_SYSTEM') == '1' else set())
hidden = [k for k in d.get('GoldenGateHiddenItemOrderKeys', []) if k not in keep]
for r in j('GoldenGateColdStartCatalogV1', {}).get('catalog', {}).get('records', []):
    k = r.get('stableIdentity', '')
    if k and k not in keep and 'surteesstudios.Bartender' not in k and k not in hidden:
        hidden.append(k)

placement = {'section': 'hidden'}
profiles = j('GoldenGateProfiles', [])
sel = d.get('GoldenGateSelectedProfileID', 'default')
for p in profiles:
    if p.get('id') == sel:
        p['hiddenItemOrderKeys'] = hidden
        p['newItemsPlacement'] = placement
if profiles:
    d['GoldenGateProfiles'] = json.dumps(profiles).encode()
d['GoldenGateHiddenItemOrderKeys'] = hidden
d['GoldenGateNewItemsPlacement'] = json.dumps(placement).encode()
d['GoldenGateHideBartenderMenuBarItem'] = False
d['GoldenGateAllowsSystemItemHiding'] = not keep        # needed to hide Wi-Fi/clock/...
d['GoldenGateAutomaticallyHidesOverflowingItems'] = True
d['GoldenGateBartenderBarAutohidesOnExit'] = True      # close on leave / focus change
# Only Bartender's own "..." or its AppleScript command opens the Bartender Bar.
# By default a click on empty menu bar space does too, and Bartender counts
# clicks on sketchybar as such: "..." opened the bar twice, i.e. closed it again.
d['GoldenGateShowingHiddenItemsTrigger'] = 'Bar item clicked'
# The notch panel keeps its music equalizer moving while music is paused, even
# though sketchybar covers it: about 10% of a CPU core for nothing.
d['notchbar.musicHideWhenPaused'] = True
with open(path, 'wb') as f:
    plistlib.dump(d, f)
print(f"  {len(hidden)} icons in Bartender's hidden section; new icons go there too")
PY
then
  print -u2 "Could not edit Bartender's prefs; left them unchanged."
  open -g -a "Bartender 7"
  exit 1
fi
defaults import $DOMAIN "$tmp" || { print -u2 "Could not import Bartender's prefs."; open -g -a "Bartender 7"; exit 1; }

if ! osascript -e 'tell application "System Events" to get the name of every login item' 2>/dev/null | grep -q "Bartender 7"; then
  osascript -e 'tell application "System Events" to make login item at end with properties {path:"/Applications/Bartender 7.app", hidden:false}' >/dev/null
fi
open -g -a "Bartender 7"
exit 0
