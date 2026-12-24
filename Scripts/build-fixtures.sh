#!/bin/bash

set -euo pipefail

compiler="x86_64-w64-mingw32-gcc"
repo_root="$(cd "$(dirname "$0")/.." && pwd)"
programs_dir="$repo_root/TestFixtures/WindowsPrograms"
common_dir="$programs_dir/common"
build_dir="$programs_dir/build"

common_flags=(
  -std=c11 -O2 -Wall -Wextra -Werror
  -static-libgcc -Wl,--no-insert-timestamp
  -I "$common_dir"
)

if ! command -v "$compiler" >/dev/null; then
  echo "MinGW w64 not found. Install it with: brew install mingw-w64" >&2
  exit 1
fi

vulkan_headers="$(brew --prefix vulkan-headers 2>/dev/null)/include"
if [ ! -f "$vulkan_headers/vulkan/vulkan.h" ]; then
  echo "Vulkan headers not found. Install them with: brew install vulkan-headers" >&2
  exit 1
fi

/bin/mkdir -p "$build_dir"

compile() {
  local name="$1"
  shift
  "$compiler" "${common_flags[@]}" "$@" -o "$build_dir/$name.exe"
  echo "Built $name.exe"
}

compile console-hello -mconsole \
  "$programs_dir/console-hello/main.c"
compile fixture-installer -mconsole \
  "$programs_dir/fixture-installer/main.c"
compile gui-window -mwindows \
  "$programs_dir/gui-window/main.c" "$common_dir/fixture.c"
compile audio-tone -mconsole \
  "$programs_dir/audio-tone/main.c" "$common_dir/fixture.c" -lwinmm
compile controller-input -mconsole \
  "$programs_dir/controller-input/main.c" "$common_dir/fixture.c" -lxinput1_4
compile window-modes -mconsole \
  "$programs_dir/window-modes/main.c" "$common_dir/fixture.c"
compile d3d11-triangle -mwindows \
  "$programs_dir/d3d11-triangle/main.c" "$common_dir/fixture.c" \
  -ld3d11 -ld3dcompiler -ldxguid
compile d3d12-clear -mconsole \
  "$programs_dir/d3d12-clear/main.c" "$common_dir/fixture.c" \
  -ld3d12 -ldxgi -ldxguid
compile dlss-check -mconsole \
  "$programs_dir/dlss-check/main.c"
compile vulkan-clear -mconsole \
  "$programs_dir/vulkan-clear/main.c" "$common_dir/fixture.c" \
  -isystem "$vulkan_headers"
compile video-decode -mconsole \
  "$programs_dir/video-decode/main.c" "$common_dir/fixture.c" \
  -lmfplat -lmfreadwrite -lmfuuid -lole32
/usr/bin/swift "$repo_root/Scripts/make-test-video.swift" "$build_dir/test-video.mp4"

echo
echo "Toolchain: $("$compiler" --version | /usr/bin/head -n 1)"
echo
echo "| Fixture | SHA 256 |"
echo "|---|---|"
for executable in "$build_dir"/*.exe; do
  hash="$(/usr/bin/shasum -a 256 "$executable" | /usr/bin/awk '{print $1}')"
  printf '| %s | %s |\n' "$(/usr/bin/basename "$executable")" "$hash"
done
