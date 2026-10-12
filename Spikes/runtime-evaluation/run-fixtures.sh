#!/bin/bash

set -euo pipefail

readonly prefix_timeout_seconds=300
readonly fixture_timeout_seconds=60
readonly timed_out_status=124
readonly console_marker="FIXTURE console-hello OK"
readonly fixtures=(console-hello gui-window d3d11-triangle)

fail() {
  echo "$1" >&2
  exit 64
}

[ "$#" -eq 2 ] || fail "Usage: $0 <path to wine binary> <route label, for example upstream-wine-10.0>"
[[ "$2" =~ ^[A-Za-z0-9._-]+$ ]] || fail "The route label may only contain letters, digits, dots, dashes and underscores."
[ -f "$1" ] && [ -x "$1" ] || fail "Not an executable file: $1"

wine_dir="$(cd "$(dirname "$1")" && pwd)"
wine="$wine_dir/$(basename "$1")"
wineserver="$wine_dir/wineserver"
label="$2"
[ -x "$wineserver" ] || fail "wineserver was not found next to $wine"
wine_version="$("$wine" --version 2>&1 | /usr/bin/head -n 1)" ||
  fail "macOS stopped Wine before it could run, usually because Gatekeeper has not approved it. See \"Approving Wine in macOS\" in Spikes/runtime-evaluation/README.md."

spike_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(cd "$spike_dir/../.." && pwd)"
build_dir="$repo_root/TestFixtures/WindowsPrograms/build"
output_dir="$spike_dir/output/$(/bin/date '+%Y%m%d-%H%M%S')-$label"
work_dir="$(/usr/bin/mktemp -d)"

export WINEPREFIX="$work_dir/prefix"
export WINEDLLOVERRIDES="mscoree,mshtml="

stop_wine() {
  "$wineserver" -k >/dev/null 2>&1 || true
}

cleanup() {
  stop_wine
  /bin/rm -rf "$work_dir"
}
trap cleanup EXIT

run_with_timeout() {
  local seconds="$1" stdout_file="$2" stderr_file="$3"
  shift 3
  "$@" >"$stdout_file" 2>"$stderr_file" &
  local pid=$!
  local waited=0
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$waited" -ge "$seconds" ]; then
      /usr/bin/pkill -TERM -P "$pid" 2>/dev/null || true
      kill "$pid" 2>/dev/null || true
      { wait "$pid"; } 2>/dev/null || true
      stop_wine
      return "$timed_out_status"
    fi
    /bin/sleep 1
    waited=$((waited + 1))
  done
  { wait "$pid"; } 2>/dev/null
}

describe_status() {
  local seconds="$1" status="$2"
  if [ "$status" -eq "$timed_out_status" ]; then
    echo "timed out after ${seconds}s"
  elif [ "$status" -ne 0 ]; then
    echo "failed, exit code $status"
  fi
}

describe_fixture() {
  local fixture="$1" status="$2" stdout_file="$3"
  local failure
  failure="$(describe_status "$fixture_timeout_seconds" "$status")"
  if [ -n "$failure" ]; then
    echo "$failure (see TestFixtures/README.md)"
  elif [ "$fixture" != "console-hello" ]; then
    echo "exit code 0; confirm the window looked right"
  elif /usr/bin/tr -d '\r' <"$stdout_file" | /usr/bin/grep -qxF "$console_marker"; then
    echo "passed"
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

echo "Running the fixtures. Watch the screen: each window stays open for about 10 seconds."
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
  echo "Prefix creation: ${prefix_result:-succeeded}"
  echo
  echo "| Fixture | Result |"
  echo "|---|---|"
  printf '%s\n' "${rows[@]}"
} | /usr/bin/tee "$output_dir/summary.md"

echo
echo "Logs saved in ${output_dir#"$repo_root"/}"
