#!/bin/bash

set -euo pipefail

readonly prefix_timeout_seconds=300
readonly fixture_timeout_seconds=60
readonly fixtures=(console-hello gui-window d3d11-triangle d3d12-clear vulkan-clear audio-tone controller-input window-modes)
readonly visual_fixtures=(gui-window d3d11-triangle d3d12-clear vulkan-clear)
readonly dxmt_libraries=(d3d11 dxgi d3d10core)

spike_dir="$(cd "$(dirname "$0")" && pwd)"
source "$spike_dir/../lib/common.sh"

[ "$#" -eq 2 ] || fail "Usage: $0 <path to wine binary> <route label, for example upstream-wine-10.0>"
require_label "$2"
use_wine "$1"
label="$2"

repo_root="$(cd "$spike_dir/../.." && pwd)"
build_dir="$repo_root/TestFixtures/WindowsPrograms/build"
output_dir="$spike_dir/output/$(/bin/date '+%Y%m%d-%H%M%S')-$label"
work_dir="$(/usr/bin/mktemp -d)"

export WINEPREFIX="$work_dir/prefix"
export WINEDLLOVERRIDES="mscoree,mshtml="

cleanup() {
  stop_wine
  /bin/rm -rf "$work_dir"
}
trap cleanup EXIT

describe_status() {
  local seconds="$1" status="$2"
  if [ "$status" -eq "$timed_out_status" ]; then
    echo "timed out after ${seconds}s"
  elif [ "$status" -ne 0 ]; then
    echo "failed, exit code $status"
  fi
}

is_visual() {
  local fixture="$1" visual
  for visual in "${visual_fixtures[@]}"; do
    [ "$visual" = "$fixture" ] && return 0
  done
  return 1
}

describe_fixture() {
  local fixture="$1" status="$2" stdout_file="$3"
  local failure report
  failure="$(describe_status "$fixture_timeout_seconds" "$status")"
  report="$(/usr/bin/tr -d '\r' <"$stdout_file" | /usr/bin/grep -m 1 "^FIXTURE $fixture OK" || true)"
  if [ -n "$failure" ]; then
    echo "$failure (see TestFixtures/README.md)"
  elif is_visual "$fixture"; then
    echo "exit code 0; confirm the window looked right"
  elif [ -n "$report" ]; then
    echo "passed ($report)"
  else
    echo "exit code 0 but the expected output is missing"
  fi
}

/bin/mkdir -p "$output_dir"
"$repo_root/Scripts/build-fixtures.sh" >"$output_dir/fixtures.md"
"$repo_root/Scripts/check-environment.sh" >"$output_dir/environment.md"

echo "Route: $label ($wine_version)"
echo "Creating a fresh Windows prefix. This can take a few minutes the first time."
run_with_timeout "$prefix_timeout_seconds" \
  "$output_dir/prefix.stdout.log" "$output_dir/prefix.stderr.log" \
  "$wine" wineboot --init && prefix_status=0 || prefix_status=$?
run_with_timeout "$prefix_timeout_seconds" /dev/null /dev/null \
  "$wineserver" -w || true
prefix_result="$(describe_status "$prefix_timeout_seconds" "$prefix_status")"

dxmt_dir="$(/usr/bin/dirname "$(/usr/bin/dirname "$wine")")/lib/dxmt/x86_64-windows"
graphics="Wine's own Direct3D (wined3d)"
if [ -d "$dxmt_dir" ]; then
  for library in "${dxmt_libraries[@]}"; do
    /bin/cp "$dxmt_dir/$library.dll" "$WINEPREFIX/drive_c/windows/system32/"
  done
  WINEDLLOVERRIDES="$WINEDLLOVERRIDES;$(IFS=,; echo "${dxmt_libraries[*]}")=n"
  graphics="DXMT, copied from ${dxmt_dir#"$HOME"/} as the app does"
fi

echo "Running the fixtures. Watch the screen and listen: windows stay open for about 10 seconds, audio-tone beeps,"
echo "controller-input listens for controller buttons for 10 seconds and window-modes switches to full screen."
rows=()
for fixture in "${fixtures[@]}"; do
  echo "  $fixture"
  stdout_file="$output_dir/$fixture.stdout.log"
  run_with_timeout "$fixture_timeout_seconds" \
    "$stdout_file" "$output_dir/$fixture.stderr.log" \
    "$wine" "$build_dir/$fixture.exe" && status=0 || status=$?
  echo "$status" >"$output_dir/$fixture.exit-code"
  rows+=("| $fixture | $(describe_fixture "$fixture" "$status" "$stdout_file") |")
done

{
  echo "# $label"
  echo
  echo "Wine: $wine_version"
  echo "Binary: $wine"
  echo "WINE_D3D_CONFIG: ${WINE_D3D_CONFIG:-not set}"
  echo "Graphics: $graphics"
  echo "Prefix creation: ${prefix_result:-succeeded}"
  echo
  echo "| Fixture | Result |"
  echo "|---|---|"
  printf '%s\n' "${rows[@]}"
} | /usr/bin/tee "$output_dir/summary.md"

echo
echo "Logs saved in ${output_dir#"$repo_root"/}"
