#!/bin/bash
set -uo pipefail
[ "$#" -ge 3 ] || { echo "Usage: $0 <folder with a snapshot prefix> <wine bin folder> <runs> [WINEDEBUG]" >&2; exit 64; }
root="$1"; wine_bin="$2"; runs="$3"; debug="${4:-}"
for i in $(seq 1 "$runs"); do
  run="$root/run$i"; rm -rf "$run"; /bin/cp -cR "$root/snapshot" "$run"
  env -u NoDefaultCurrentDirectoryInExePath WINEPREFIX="$run" WINEDLLOVERRIDES="mscoree,mshtml=" WINEDEBUG="$debug" \
    "$wine_bin/wine" "$run/drive_c/Program Files (x86)/Steam/steam.exe" > "$root/run$i.log" 2>&1 &
  for t in $(seq 1 30); do
    /bin/sleep 2
    if /usr/bin/grep -aq -E "Unhandled|nested exception" "$root/run$i.log"; then break; fi
  done
  /bin/sleep 3
  progress="$(/usr/bin/grep -a "Downloading update (" "$run/drive_c/Program Files (x86)/Steam/logs/bootstrap_log.txt" 2>/dev/null | /usr/bin/tail -1 | /usr/bin/sed -E 's/.*\(([0-9,]+) of.*/\1/')"
  crash="$(/usr/bin/grep -a -m1 -oE "Unhandled [a-z ]+ on [a-z]+ access to [0-9A-Fa-f]+ at address [0-9A-Fa-f]+|nested exception on signal stack addr 0x[0-9a-f]+" "$root/run$i.log")"
  echo "run $i: downloaded ${progress:-0} KB; ${crash:-no crash}"
  WINEPREFIX="$run" "$wine_bin/wineserver" -k 2>/dev/null; wait 2>/dev/null
done
