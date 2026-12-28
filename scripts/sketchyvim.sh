#!/bin/zsh -f
# v1.0.11 never reaps the shell it starts for each mode or command-line change.
# Pin the upstream signal fix. Keep a stable binary so Accessibility survives reruns.
set -euo pipefail
revision=6d55a117820395abc07784c9cafd7229f12b1db1
app="$HOME/Applications/SketchyVim-${revision[1,7]}"
fixed="$app/svim-fixed"
agents="$HOME/Library/LaunchAgents"
label=local.sketchyvim
domain="gui/$UID"
mode=${1:-install}
fail() { print -u2 -r -- "$*"; exit 1; }

case "$mode" in
  install|--build|--status|--restore) ;;
  *) fail "Usage: $0 [--build|--status|--restore]" ;;
esac

# Reuse an existing Homebrew agent, including its PATH and other settings.
# A fresh installation needs neither the formula nor a second service.
if [[ -f $agents/homebrew.mxcl.svim.plist ]]; then
  [[ ! -e $agents/$label.plist ]] || fail "Both SketchyVim agents exist. Check LaunchAgents before switching."
  label=homebrew.mxcl.svim
fi
plist="$agents/$label.plist"
job="$domain/$label"
current=""
if [[ -e $plist || -L $plist ]]; then
  [[ -f $plist && -O $plist && ! -L $plist && $(plutil -extract Label raw "$plist") == "$label" ]] ||
    fail "Unexpected agent at $plist"
  [[ $(plutil -extract ProgramArguments raw "$plist") == 1 ]] || fail "Unexpected SketchyVim arguments."
  current=$(plutil -extract ProgramArguments.0 raw "$plist")
  if [[ $current != "$fixed" ]]; then
    [[ $label == homebrew.mxcl.svim && ( $current == /opt/homebrew/opt/svim/bin/svim || $current == /usr/local/opt/svim/bin/svim ) ]] ||
      fail "Refusing to replace a custom SketchyVim command."
  fi
fi

running() {
  local pid
  pid=$(launchctl print "$job" 2>/dev/null | awk '/^[[:space:]]*pid = / {print $3}') || return 1
  [[ -n $pid && $(ps -p "$pid" -o comm=) == "$1" ]]
}
if [[ $mode == --status ]]; then
  [[ $current == "$fixed" ]] && running "$fixed" || fail "Fixed SketchyVim is not active."
  print -r -- "Running $fixed"
  exit 0
fi

build() (
  mkdir -p "$app"
  [[ -O $app && ! -L $app ]] || fail "Check ownership of $app"
  if [[ ! -e $fixed ]]; then
    local src
    src=$(mktemp -d "$app/.build.XXXXXXXX")
    trap 'rm -rf -- "$src"' EXIT
    git init -q "$src"
    git -C "$src" fetch -q --depth=1 https://github.com/FelixKratz/SketchyVim.git "$revision"
    git -C "$src" checkout -q --detach "$revision"
    make -C "$src"
    codesign --verify --strict "$src/bin/svim"
    mv -n "$src/bin/svim" "$fixed"
  fi
  [[ -x $fixed && -O $fixed && ! -L $fixed ]] || fail "Check the binary at $fixed"
  codesign --verify --strict "$fixed"
  print -r -- "SketchyVim build ready at $fixed"
)

if [[ $mode == --restore ]]; then
  [[ $current == "$fixed" ]] || exit 0
  target=""
  if [[ $label == homebrew.mxcl.svim ]]; then
    target=$(plutil -extract ProgramArguments.0 raw "$app/original.plist")
    [[ ( $target == /opt/homebrew/opt/svim/bin/svim || $target == /usr/local/opt/svim/bin/svim ) && -x $target ]] ||
      fail "The original Homebrew binary is unavailable."
  fi
else
  build
  [[ $mode != --build ]] || exit 0
  target="$fixed"
  if [[ $current == "$target" ]] && running "$target"; then exit 0; fi
fi

mkdir -p "$agents"
tmp=$(mktemp -d "$agents/.sketchyvim.XXXXXXXX")
loaded=0
rollback=0
cleanup() {
  if (( rollback )); then
    launchctl bootout "$job" 2>/dev/null || true
    if [[ -f $tmp/old ]]; then
      mv -f "$tmp/old" "$plist"
      if (( loaded )); then launchctl bootstrap "$domain" "$plist"; fi
    else
      rm -f "$plist"
    fi
    print -u2 'Restored the previous SketchyVim configuration.'
  fi
  rm -rf -- "$tmp"
}
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
if [[ -n $current ]]; then
  cp -p "$plist" "$tmp/old"
  cp -p "$plist" "$tmp/new"
  if [[ $current != "$fixed" ]]; then cp -p "$tmp/old" "$app/original.plist"; fi
  # plutil -replace on an array index can insert a second argument on macOS.
  if [[ -n $target ]]; then
    /usr/libexec/PlistBuddy -c "Set :ProgramArguments:0 $target" "$tmp/new"
  fi
else
  plutil -create xml1 "$tmp/new"
  plutil -insert Label -string "$label" "$tmp/new"
  plutil -insert ProgramArguments -json '[]' "$tmp/new"
  plutil -insert ProgramArguments.0 -string "$target" "$tmp/new"
  plutil -insert KeepAlive -bool YES "$tmp/new"
  plutil -insert ProcessType -string Interactive "$tmp/new"
  plutil -insert EnvironmentVariables -json '{}' "$tmp/new"
  plutil -insert EnvironmentVariables.PATH -string '/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin' "$tmp/new"
fi
plutil -lint "$tmp/new" >/dev/null
if [[ -n $target ]]; then
  [[ $(plutil -extract ProgramArguments raw "$tmp/new") == 1 &&
     $(plutil -extract ProgramArguments.0 raw "$tmp/new") == "$target" ]] || fail "Invalid SketchyVim command."
fi
if launchctl print "$job" >/dev/null 2>&1; then
  [[ -f $tmp/old ]] || fail "Existing service has no matching plist."
  loaded=1
  launchctl bootout "$job"
fi
rollback=1
if [[ -z $target ]]; then
  rm "$plist"
else
  mv -f "$tmp/new" "$plist"
  launchctl bootstrap "$domain" "$plist"
  # An unapproved binary exits immediately. Check twice before keeping the change.
  sleep 2
  if ! running "$target"; then
    fail "Could not start $target. Check Privacy & Security → Accessibility, then rerun this script."
  fi
  sleep 1
  running "$target" || fail "SketchyVim exited during startup."
fi
rollback=0
print -r -- "SketchyVim service updated (${target:-removed})."
