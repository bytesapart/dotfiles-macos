#!/usr/bin/env bash
# Edits files with a made-up key in the nvim of this checkout, and looks for
# the key in everything nvim leaves behind. Needs the plugins installed.
root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
# plugins look for updates when nvim starts: not from a test
export http_proxy=http://127.0.0.1:9 https_proxy=http://127.0.0.1:9 all_proxy=http://127.0.0.1:9

# edit <file> <how to open it>: yank the old key, replace it, save, and list
# where it can still be found (also while nvim is open: the swap file)
edit() {
  local dir state open=$2 found
  dir=$(mktemp -d "$tmp/XXXXXX"); state=$dir/state
  mkdir -p "$state" "$(dirname "$dir/work/$1")"
  printf 'API_KEY=FAKE-OLD-123\nOTHER=1\n' > "$dir/work/$1"
  local args=("$dir/work/$1")
  [ "$open" = later ] && args=(-c "edit $dir/work/$1")
  XDG_CONFIG_HOME=$root/.config XDG_STATE_HOME=$state nvim --headless "${args[@]}" \
    -c 'normal! yy' -c 's/FAKE-OLD-123/FAKE-NEW-456/' -c 'write' \
    -c 'normal! u' -c "call writefile([getline(1)], '$dir/undone')" -c 'redo' \
    -c 'preserve' -c "call system('grep -rlaE FAKE- $state > $dir/open')" \
    -c 'qall!' > "$dir/out" 2>&1
  found=$( (cat "$dir/open"; grep -rlaE FAKE- "$state") 2>/dev/null | sed "s#$state/##" | sort -u)
  grep -q OLD "$dir/undone" 2>/dev/null || found="undo does not work: $(head -c 300 "$dir/out")"
  printf '%s' "$found"
}

expect() { # <clean|kept> <file> <open>
  local found; found=$(edit "$2" "$3")
  if { [ "$1" = clean ] && [ -n "$found" ]; } || { [ "$1" = kept ] && [[ $found != *undo/* ]]; }; then
    echo "  FAIL  $2 ($3): expected $1, found: ${found:-nothing}"; touch "$tmp/failed"
  else
    echo "  pass  $2 (opened $3): $1"
  fi
}

command -v nvim >/dev/null && [ -d "${XDG_DATA_HOME:-$HOME/.local/share}/nvim/lazy/LazyVim" ] ||
  { echo "nvim: skipped, it or its plugins are not installed"; exit 0; }
expect clean .env later &
for file in .env .env.local prod.env .ssh/id_test server.pem; do expect clean "$file" first & done
expect kept notes.txt first &   # other files keep their undo history
wait
[ -e "$tmp/failed" ] && exit 1
echo "nvim: leaves no copies of files with secrets"
