#!/bin/bash

set -euo pipefail

readonly version="0.3.3"
readonly checksum="efb11b3fe89921f8b76a6b67fbf00c3d0babc8fd2357ac83a427df7245d58894"
readonly download="https://github.com/buricodes/susi/releases/download/v$version/Susi.dmg"
readonly identifier="dev.susi.app"
readonly minimum_macos=15

stop() {
  echo "Susi was not installed: $1" >&2
  exit 1
}

bundle_identifier() {
  /usr/bin/plutil -extract CFBundleIdentifier raw -o - "$1/Contents/Info.plist"
}

check_mac() {
  [[ "$(/usr/bin/uname -s)" == "Darwin" ]] || stop "it only runs on a Mac."
  [[ "$(/usr/sbin/sysctl -in hw.optional.arm64)" == "1" ]] || stop "it needs a Mac with Apple Silicon (M1 or later)."
  local macos
  macos="$(/usr/bin/sw_vers -productVersion)"
  [[ "${macos%%.*}" -ge "$minimum_macos" ]] || stop "it needs macOS $minimum_macos or later, and this Mac has $macos."
}

check_not_running() {
  if /usr/bin/pgrep -qx Susi; then
    stop "Susi is open. Close your games, quit Susi and run this again."
  fi
}

check_replaceable() {
  [[ -e "$1" ]] || return 0
  [[ "$(bundle_identifier "$1")" == "$identifier" ]] || stop "$1 is a different app. Move it away first."
}

clean_up() {
  if [[ -d "$work/mount/Susi.app" ]]; then
    /usr/bin/hdiutil detach -quiet "$work/mount" || true
  fi
  if [[ -d "$work/previous/Susi.app" && ! -e "$app" ]]; then
    /bin/mv "$work/previous/Susi.app" "$app"
  fi
  /bin/rm -rf "$work"
}

main() {
  check_mac
  check_not_running

  local folder="/Applications"
  if [[ ! -w "$folder" ]]; then
    folder="$HOME/Applications"
    /bin/mkdir -p "$folder"
  fi
  app="$folder/Susi.app"
  check_replaceable "$app"

  work="$(/usr/bin/mktemp -d "$folder/.susi-install.XXXXXX")"
  trap clean_up EXIT
  /bin/mkdir "$work/mount" "$work/previous"

  echo "Downloading Susi $version"
  /usr/bin/curl --fail --location --proto '=https' --proto-redir '=https' --progress-bar \
    --output "$work/Susi.dmg" "$download" || stop "the download failed."
  echo "$checksum  $work/Susi.dmg" | /usr/bin/shasum -a 256 --check --status \
    || stop "the download does not match its published fingerprint."

  /usr/bin/hdiutil attach -quiet -nobrowse -readonly -mountpoint "$work/mount" "$work/Susi.dmg" \
    || stop "the disk image could not be opened."
  /usr/bin/ditto "$work/mount/Susi.app" "$work/Susi.app"
  /usr/bin/codesign --verify --deep --strict "$work/Susi.app" || stop "the app is damaged."

  if [[ -e "$app" ]]; then
    /bin/mv "$app" "$work/previous/"
  fi
  /bin/mv "$work/Susi.app" "$app"

  echo "Susi $version is in $folder."
  if ! /usr/bin/arch -x86_64 /usr/bin/true 2>/dev/null; then
    echo "Susi also needs Rosetta 2, from Apple. To install it, run: softwareupdate --install-rosetta"
  fi
  echo "To open it, run: open \"$app\""
}

main
