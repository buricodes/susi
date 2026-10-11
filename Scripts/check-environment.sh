#!/bin/bash
#
# check-environment.sh
#
# Prints the details of this Mac that Phase 0 needs to record in
# docs/FEASIBILITY.md (roadmap item P0.1).
#
# Read only: it never needs sudo, never installs anything and never changes
# any setting. It uses only tools that ship with macOS.
#
# Usage:
#   Scripts/check-environment.sh
#
# Copy the whole output into the "Environment" section of docs/FEASIBILITY.md.

# Deliberately not "set -e": this is a read only report and must keep going
# when one check fails, printing "unknown" instead of stopping.
set -uo pipefail

# Prints a label and value as an aligned Markdown table row.
row() {
  printf '| %-26s | %s |\n' "$1" "$2"
}

# Runs a command and prints its output, or a fallback if it fails.
value_or() {
  local fallback="$1"
  shift
  local out
  if out="$("$@" 2>/dev/null)" && [ -n "$out" ]; then
    printf '%s' "$out"
  else
    printf '%s' "$fallback"
  fi
}

if [ "$(uname -s)" != "Darwin" ]; then
  echo "This script only runs on macOS." >&2
  exit 1
fi

# Hardware
model_name="$(/usr/sbin/system_profiler SPHardwareDataType 2>/dev/null \
  | /usr/bin/awk -F': ' '/Model Name/ {print $2; exit}')"
model_id="$(value_or "unknown" /usr/sbin/sysctl -n hw.model)"
chip="$(value_or "unknown" /usr/sbin/sysctl -n machdep.cpu.brand_string)"
arch="$(/usr/bin/uname -m)"
memory_bytes="$(value_or 0 /usr/sbin/sysctl -n hw.memsize)"
memory_gb=$((memory_bytes / 1024 / 1024 / 1024))

# Operating system
os_name="$(value_or "unknown" /usr/bin/sw_vers -productName)"
os_version="$(value_or "unknown" /usr/bin/sw_vers -productVersion)"
os_build="$(value_or "unknown" /usr/bin/sw_vers -buildVersion)"

# Developer tools.
# Calling xcodebuild or swift when no developer tools are installed makes
# macOS pop up an installer, so check xcode-select first.
if dev_dir="$(/usr/bin/xcode-select -p 2>/dev/null)"; then
  if [[ "$dev_dir" == */CommandLineTools ]]; then
    xcode="not selected (only the command line tools are active)"
  else
    xcode="$(value_or "not found" /usr/bin/xcodebuild -version | /usr/bin/tr '\n' ' ')"
  fi
  swift_version="$(value_or "not found" /usr/bin/swift --version | /usr/bin/head -n 1)"
else
  dev_dir="not installed"
  xcode="not installed"
  swift_version="not installed"
fi

# Rosetta 2: the reliable test is whether an Intel program can actually run.
if [ "$arch" != "arm64" ]; then
  rosetta="not applicable (this is not an Apple Silicon Mac)"
elif /usr/bin/arch -x86_64 /usr/bin/true 2>/dev/null; then
  rosetta="installed"
else
  rosetta="NOT installed"
fi

# Homebrew is optional, so only report it.
if brew_path="$(command -v brew)"; then
  brew="$(value_or "found at $brew_path" "$brew_path" --version | /usr/bin/head -n 1)"
else
  brew="not installed (optional)"
fi

# Disk space on the volume that holds the home folder.
disk_free="$(/bin/df -h "$HOME" | /usr/bin/awk 'NR == 2 {print $4 " free of " $2}')"

echo "Environment check, $(/bin/date '+%Y-%m-%d %H:%M %Z')"
echo
row "Item" "Value"
row "---" "---"
row "Mac model" "${model_name:-unknown} ($model_id)"
row "Chip" "$chip"
row "Architecture" "$arch"
row "Memory" "${memory_gb} GB"
row "macOS" "$os_name $os_version (build $os_build)"
row "Developer directory" "$dev_dir"
row "Xcode" "$xcode"
row "Swift" "$swift_version"
row "Rosetta 2" "$rosetta"
row "Homebrew" "$brew"
row "Disk space (home volume)" "$disk_free"

if [ "$rosetta" = "NOT installed" ]; then
  echo
  echo "Rosetta 2 is required for Wine. Install it yourself with:"
  echo "  softwareupdate --install-rosetta"
fi
