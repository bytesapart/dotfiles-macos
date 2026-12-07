#!/bin/zsh
# Stop background agents/daemons and login items that only burn RAM/CPU from
# starting at login. Safe on any Mac: every entry is skipped unless the app or
# its launchd plist is actually installed, and re-running is a no-op.
#
#   zsh scripts/disable-startup-bloat.sh            # disable + quit now
#   zsh scripts/disable-startup-bloat.sh --dry-run  # show what would happen
#   zsh scripts/disable-startup-bloat.sh --undo     # re-enable everything
#
# Uses `launchctl disable`, an override stored by launchd itself, so apps
# rewriting their own plists cannot quietly turn themselves back on. System
# daemons need sudo (asked once, only if any are installed). The apps keep
# working when opened by hand.
set -u
MODE=disable
case "${1:-}" in
  --dry-run) MODE=dry ;;
  --undo) MODE=undo ;;
  "") ;;
  *) print "usage: $0 [--dry-run|--undo]"; exit 2 ;;
esac

UID_N=$(id -u)
say()  { print -P "%F{magenta}==>%f $*"; }
did()  { print -P "  %F{green}✓%f $*"; }
skip() { print -P "  %F{blue}-%f $*"; }

# label | presence check (glob; first match must exist) | note
# gui/<uid> domain (no sudo):
USER_JOBS=(
  # Adobe Creative Cloud / Acrobat background
  "com.adobe.AdobeCreativeCloud|/Library/LaunchAgents/com.adobe.AdobeCreativeCloud.plist|Creative Cloud"
  "com.adobe.AdobeDesktopService|/Library/LaunchAgents/com.adobe.AdobeDesktopService.plist|Adobe Desktop Service"
  "com.adobe.ccxprocess|/Library/LaunchAgents/com.adobe.ccxprocess.plist|CC Content Manager"
  "com.adobe.GC.Scheduler-1.0|/Library/LaunchAgents/com.adobe.GC.*.plist|Adobe Genuine scheduler"
  "com.adobe.CCLibrary|/Applications/Utilities/Adobe Creative Cloud|CC Library listener"
  "@/Library/LaunchAgents/com.adobe.ARMDCHelper.*.plist||Acrobat update helper"
  # CleanMyMac
  "com.macpaw.CleanMyMac5.Menu|/Applications/CleanMyMac*.app|CleanMyMac menu"
  "com.macpaw.CleanMyMac5.HealthMonitor|/Applications/CleanMyMac*.app|CleanMyMac Health Monitor"
  "com.macpaw.CleanMyMac5.Updater|$HOME/Library/LaunchAgents/com.macpaw.CleanMyMac5.Updater.plist|CleanMyMac updater"
  # Logitech G HUB
  "com.logi.ghub|/Library/LaunchAgents/com.logi.ghub.plist|Logitech G HUB agent"
  # Updaters & misc
  "com.google.GoogleUpdater.wake|$HOME/Library/LaunchAgents/com.google.GoogleUpdater.wake.plist|GoogleUpdater"
  "com.valvesoftware.steamclean|$HOME/Library/LaunchAgents/com.valvesoftware.steamclean.plist|Steam cleaner"
  "com.DigiDNA.iMazing2Mac.Mini|$HOME/Library/LaunchAgents/com.DigiDNA.iMazing2Mac.Mini.plist|iMazing Mini"
  "org.virtualbox.vboxwebsvc|$HOME/Library/LaunchAgents/org.virtualbox.vboxwebsrv.plist|VirtualBox web service"
  "com.epson.RemotePrintIOHelper|/Library/LaunchAgents/com.epson.RemotePrintIOHelper.plist|Epson remote print helper"
  "com.meta.mqrd.launcher|/Applications/Meta Quest Virtual Display.app|Meta Quest Virtual Display launcher"
  "com.jetbrains.toolbox|/Applications/JetBrains Toolbox.app|JetBrains Toolbox"
)
# system domain (sudo):
SYSTEM_JOBS=(
  "Adobe_Genuine_Software_Integrity_Service|/Library/LaunchDaemons/com.adobe.agsservice.plist|Adobe Genuine service"
  "com.adobe.acc.installer.v2|/Library/LaunchDaemons/com.adobe.acc.installer.v2.plist|CC installer daemon"
  "com.adobe.ARMDC.Communicator|/Library/LaunchDaemons/com.adobe.ARMDC.Communicator.plist|Acrobat updater"
  "com.adobe.ARMDC.SMJobBlessHelper|/Library/LaunchDaemons/com.adobe.ARMDC.SMJobBlessHelper.plist|Acrobat updater helper"
  "com.macpaw.CleanMyMac5.Agent|/Library/LaunchDaemons/com.macpaw.CleanMyMac5.Agent.plist|CleanMyMac agent"
  "com.logi.ghub.updater|/Library/LaunchDaemons/com.logi.ghub.updater.plist|Logitech G HUB updater"
  "com.epson.RemotePrintIODaemon|/Library/LaunchDaemons/com.epson.RemotePrintIODaemon.plist|Epson remote print daemon"
)
# Classic login items (System Settings > General > Login Items):
LOGIN_ITEMS=("Notion" "Steam" "Acrobat Collaboration Synchronizer")
# Processes to quit right away (pkill -f patterns):
KILL_PATTERNS=(
  'Creative Cloud.app' 'Adobe Desktop Service' 'CCXProcess' 'CCLibrary'
  'Creative Cloud Helper' 'AdobeResourceSynchronizer' 'Adobe Crash Processor'
  'CleanMyMac_5_Menu' 'CleanMyMac_5_HealthMonitor' 'lghub_agent' 'lghub.app/Contents/MacOS/lghub$'
  'Meta Quest Virtual Display'
)

present() { local g="$1"; [[ -z "$g" ]] && return 1; local m=( ${~g}(N) ); (( ${#m} )); }

# Returns "label|note" lines for installed entries.
resolve() {
  local e label check note
  for e in "$@"; do
    label="${e%%|*}"; check="${${e#*|}%%|*}"; note="${e##*|}"
    if [[ "$label" == @* ]]; then          # label read from a (hash-named) plist
      local m=( ${~label#@}(N) )
      (( ${#m} )) || { skip "$note (not installed)"; continue; }
      label=$(plutil -extract Label raw "${m[1]}" 2>/dev/null) || continue
    elif ! present "$check"; then
      skip "$note (not installed)"; continue
    fi
    print -r -- "$label|$note"
  done
}

act() {  # act <domain> <label> <note> [sudo]
  local dom="$1" label="$2" note="$3" pre="${4:-}"
  case $MODE in
    dry)  did "would disable $dom/$label  ($note)" ;;
    undo) $=pre launchctl enable "$dom/$label" && did "enabled $note" ;;
    *)    $=pre launchctl disable "$dom/$label" && $=pre launchctl bootout "$dom/$label" 2>/dev/null
          did "$note" ;;
  esac
}

say "User agents / login helpers"
for line in "${(@f)$(resolve "${USER_JOBS[@]}")}"; do
  [[ -z "$line" || "$line" != *"|"* ]] && { [[ -n "$line" ]] && print -r -- "$line"; continue; }
  act "gui/$UID_N" "${line%%|*}" "${line#*|}"
done

say "System daemons (sudo)"
sys=( "${(@f)$(resolve "${SYSTEM_JOBS[@]}")}" )
todo=( ${(M)sys:#*|*} )
for l in ${sys:#*|*}; do [[ -n "$l" ]] && print -r -- "$l"; done
if (( ${#todo} )); then
  [[ $MODE == dry ]] || sudo -v || { print "  sudo refused; skipping system daemons"; todo=(); }
  for line in $todo; do act system "${line%%|*}" "${line#*|}" sudo; done
fi

say "Login items"
current=$(osascript -e 'tell application "System Events" to get the name of every login item' 2>/dev/null)
for item in $LOGIN_ITEMS; do
  if [[ $MODE == undo ]]; then skip "$item (re-add by hand in System Settings if wanted)"; continue; fi
  if [[ ", $current, " == *", $item, "* ]]; then
    if [[ $MODE == dry ]]; then did "would remove login item $item"
    else osascript -e "tell application \"System Events\" to delete login item \"$item\"" >/dev/null && did "removed $item"; fi
  else
    skip "$item (not a login item)"
  fi
done

# Notion re-registers its login item on launch unless its own setting is off.
NOTION_STATE="$HOME/Library/Application Support/Notion/state.json"
if [[ -f "$NOTION_STATE" ]] && grep -q '"isOpenAtLoginEnabled": *true' "$NOTION_STATE"; then
  if [[ $MODE == disable ]]; then
    sed -i '' -E 's/"isOpenAtLoginEnabled": *true/"isOpenAtLoginEnabled": false/' "$NOTION_STATE" && did "Notion: open-at-login setting off"
  elif [[ $MODE == dry ]]; then did "would turn off Notion's open-at-login setting"; fi
fi

if [[ $MODE == disable ]]; then
  say "Quitting what is running now"
  for p in $KILL_PATTERNS; do pkill -f "$p" 2>/dev/null && did "quit $p"; done
fi

say "Done. Undo with: zsh $0 --undo"
