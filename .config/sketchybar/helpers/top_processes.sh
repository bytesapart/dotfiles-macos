#!/bin/sh
# top_processes.sh cpu|memory: the five apps that use most of it, as
# "<name><tab><amount>". The helper processes of an app count towards it.
names='
  function app(path) {
    sub(/.*\//, "", path)
    sub(/ Helper.*/, "", path)         # Google Chrome Helper (Renderer)
    sub(/-[0-9a-f]{16}$/, "", path)    # test binaries of cargo
    return path
  }'
case $1 in
  cpu) # percent of one core, like Activity Monitor
    ps -Axo pcpu=,comm= | awk "$names"'
      { amount = $1; $1 = ""; sub(/^ /, ""); sum[app($0)] += amount }
      END { for (name in sum) printf "%d\t%s\t%d%%\n", sum[name], name, sum[name] }' ;;
  memory) # including what is compressed or swapped out, which ps leaves out
    { ps -Axo pid=,comm=; echo ---; top -l 1 -o mem -n 60 -stats pid,mem; } | awk "$names"'
      /^---$/ { sizes = 1; next }
      !sizes { pid = $1; $1 = ""; sub(/^ /, ""); path[pid] = $0; next }
      $1 in path && $2 ~ /^[0-9.]+[KMG]/ {
        mb = $2 + 0
        if ($2 ~ /G/) mb *= 1024
        if ($2 ~ /K/) mb /= 1024
        sum[app(path[$1])] += mb
      }
      END { for (name in sum) printf "%d\t%s\t%.1f GB\n", sum[name], name, sum[name] / 1024 }' ;;
esac | sort -rn | head -5 | cut -f 2-
