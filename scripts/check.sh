#!/bin/bash
# Checks the dotfiles without changing anything on this Mac. Run it before a
# commit; takes a few seconds and fails if anything is wrong.
#   -v  also list the checks that passed
cd "$(dirname "$0")/.." || exit 1
results=$(mktemp -d) || exit 1
trap 'rm -rf "$results"' EXIT

syntax() {
  local file line failed=0 count=0
  while IFS= read -r file; do
    [ -f "$file" ] || continue
    line=$(head -n 1 "$file" | tr -d '\0')
    case $file:$line in
      *.lua:* | *:'#!'*lua*)       luac -p "$file" ;;
      .zshrc:* | *:'#!'*zsh*)      zsh -n "$file" ;;
      *:'#!'*bash*)                bash -n "$file" ;;
      *:'#!'*/sh* | *:'#!'*env\ sh*) sh -n "$file" ;;
      *.py:*)                      python3 -I -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$file" ;;
      *) continue ;;
    esac || { echo "  FAIL  $file"; failed=1; }
    count=$((count + 1))
  done < <(if [ -e .git ]; then git ls-files -co --exclude-standard
           else git --git-dir="$HOME/dotfiles" --work-tree=. ls-files; fi)
  [ "$failed" = 0 ] && echo "syntax: $count files are fine" || echo "syntax: FAILED"
  return $failed
}

syntax                         >"$results/1" 2>&1 & jobs[1]=$!
lua scripts/tests/shortcuts.lua >"$results/2" 2>&1 & jobs[2]=$!
lua scripts/tests/bar.lua       >"$results/3" 2>&1 & jobs[3]=$!
bash scripts/tests/nvim_secrets.sh >"$results/4" 2>&1 & jobs[4]=$!
zsh -f scripts/tests/history.zsh   >"$results/5" 2>&1 & jobs[5]=$!

status=0
for i in 1 2 3 4 5; do
  if wait "${jobs[$i]}"; then
    if [ "$1" = -v ]; then cat "$results/$i"; else tail -n 1 "$results/$i"; fi
  else
    status=1
    grep -v '^  pass' "$results/$i"
  fi
done
exit $status
