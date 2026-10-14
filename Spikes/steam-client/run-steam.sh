#!/bin/bash

set -euo pipefail

readonly installer_url="https://cdn.fastly.steamstatic.com/client/installer/SteamSetup.exe"
readonly prefix_timeout_seconds=300
readonly installer_timeout_seconds=600
readonly observe_seconds="${STEAM_OBSERVE_SECONDS:-900}"
readonly poll_seconds=30

spike_dir="$(cd "$(dirname "$0")" && pwd)"
source "$spike_dir/../lib/common.sh"

[ "$#" -ge 2 ] || fail "Usage: $0 <path to wine binary> <route label> [Steam arguments...]"
require_label "$2"
use_wine "$1"
label="$2"
steam_arguments=("${@:3}")

output_dir="$spike_dir/output/$(/bin/date '+%Y%m%d-%H%M%S')-$label"
work_dir="$(/usr/bin/mktemp -d)"
steam_dir="$work_dir/prefix/drive_c/Program Files (x86)/Steam"

export WINEPREFIX="$work_dir/prefix"
export WINEDLLOVERRIDES="mscoree,mshtml="

cleanup() {
  stop_wine
  /bin/rm -rf "$work_dir"
}
trap cleanup EXIT

count_processes() {
  { /usr/bin/pgrep -i -f "$1" 2>/dev/null || true; } | /usr/bin/wc -l | /usr/bin/tr -d ' '
}

describe() {
  if [ "$1" -eq 0 ]; then
    echo "succeeded"
  elif [ "$1" -eq "$timed_out_status" ]; then
    echo "timed out"
  else
    echo "failed, exit code $1"
  fi
}

/bin/mkdir -p "$output_dir"
installer="$work_dir/SteamSetup.exe"
/usr/bin/curl -fsSL -o "$installer" "$installer_url"
installer_hash="$(/usr/bin/shasum -a 256 "$installer" | /usr/bin/awk '{print $1}')"

echo "Route: $label ($wine_version)"
echo "Creating a fresh Windows prefix."
run_with_timeout "$prefix_timeout_seconds" \
  "$output_dir/prefix.stdout.log" "$output_dir/prefix.stderr.log" \
  "$wine" wineboot --init && prefix_status=0 || prefix_status=$?
run_with_timeout "$prefix_timeout_seconds" /dev/null /dev/null "$wineserver" -w || true

echo "Installing the Windows Steam client silently."
run_with_timeout "$installer_timeout_seconds" \
  "$output_dir/installer.stdout.log" "$output_dir/installer.stderr.log" \
  "$wine" "$installer" /S && installer_status=0 || installer_status=$?
run_with_timeout "$prefix_timeout_seconds" /dev/null /dev/null "$wineserver" -w || true

steam_installed="no"
if [ -f "$steam_dir/steam.exe" ]; then steam_installed="yes"; fi
peak_webhelpers=0
steam_seconds=0

if [ "$steam_installed" = "yes" ]; then
  echo "Starting Steam. Watch the screen for the Steam login window. Do not log in."
  "$wine" "$steam_dir/steam.exe" ${steam_arguments[@]+"${steam_arguments[@]}"} >"$output_dir/steam.stdout.log" 2>"$output_dir/steam.stderr.log" &
  steam_pid=$!
  while [ "$steam_seconds" -lt "$observe_seconds" ]; do
    /bin/sleep "$poll_seconds"
    steam_seconds=$((steam_seconds + poll_seconds))
    webhelpers="$(count_processes steamwebhelper.exe)"
    if [ "$webhelpers" -gt "$peak_webhelpers" ]; then peak_webhelpers="$webhelpers"; fi
    echo "  ${steam_seconds}s: steam.exe running: $(count_processes 'steam\.exe'), steamwebhelper.exe processes: $webhelpers"
  done
  stop_wine
  { wait "$steam_pid"; } 2>/dev/null || true
  if [ -d "$steam_dir/logs" ]; then /bin/cp -R "$steam_dir/logs" "$output_dir/steam-logs"; fi
fi

{
  echo "# $label"
  echo
  echo "Wine: $wine_version"
  echo "Binary: $wine"
  echo "Installer: $installer_url (SHA 256 $installer_hash)"
  echo "Steam arguments: ${steam_arguments[*]:-none}"
  echo
  echo "| Step | Result |"
  echo "|---|---|"
  echo "| Prefix creation | $(describe "$prefix_status") |"
  echo "| Silent install | $(describe "$installer_status") |"
  echo "| steam.exe present | $steam_installed |"
  echo "| Observed for | ${steam_seconds}s |"
  echo "| Most steamwebhelper.exe processes seen | $peak_webhelpers |"
  echo "| Login window seen | confirm by eye |"
} | /usr/bin/tee "$output_dir/summary.md"

echo
echo "Logs saved in ${output_dir#"$(cd "$spike_dir/../.." && pwd)"/}"
