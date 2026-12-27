#!/bin/bash

set -euo pipefail

readonly dxmt_version="v0.80"
readonly dxmt_url="https://github.com/3Shain/dxmt/releases/download/v0.80/dxmt-v0.80-builtin.tar.gz"
readonly dxmt_sha256="8f260e36b5739e68f3bad613381441385c4dc7b85b78ba8de653d5a6a264529d"
readonly direct3d_dlls=(d3d10core d3d11 dxgi)
readonly architectures=(x86_64-windows i386-windows)
readonly builtin_marker_offset=64
readonly builtin_marker_length=16

spike_dir="$(cd "$(dirname "$0")" && pwd)"
source "$spike_dir/../lib/common.sh"

[ "$#" -eq 2 ] || fail "Usage: $0 <wine install directory> <work directory>"
wine_lib_dir="$1/lib/wine"
dxmt_lib_dir="$1/lib/dxmt"
[ -d "$wine_lib_dir/x86_64-unix" ] || fail "Not a Wine install directory: $1"
/bin/mkdir -p "$2"
work_dir="$(cd "$2" && pwd)"

clear_builtin_marker() {
  /bin/dd if=/dev/zero of="$1" bs=1 seek="$builtin_marker_offset" count="$builtin_marker_length" conv=notrunc \
    2>/dev/null
}

archive="$(download_verified "$dxmt_url" 256 "$dxmt_sha256" "$work_dir")"
extract_dir="$work_dir/dxmt-$dxmt_version"
/bin/rm -rf "$extract_dir"
/bin/mkdir -p "$extract_dir"
/usr/bin/tar -xzf "$archive" -C "$extract_dir"
release_dir="$extract_dir/$dxmt_version"

/bin/cp "$release_dir/x86_64-unix/winemetal.so" "$wine_lib_dir/x86_64-unix/"
for architecture in "${architectures[@]}"; do
  /bin/cp "$release_dir/$architecture/winemetal.dll" "$wine_lib_dir/$architecture/"
  /bin/mkdir -p "$dxmt_lib_dir/$architecture"
  for dll in "${direct3d_dlls[@]}"; do
    /bin/cp "$release_dir/$architecture/$dll.dll" "$dxmt_lib_dir/$architecture/"
    clear_builtin_marker "$dxmt_lib_dir/$architecture/$dll.dll"
  done
done

/bin/mkdir -p "$1/share/susi/licenses"
/bin/cp "$spike_dir"/notices/dxmt-* "$1/share/susi/licenses/"
echo "DXMT: https://github.com/3Shain/dxmt at tag $dxmt_version, built with LLVM 15.0.7" >>"$1/share/susi/licenses/SOURCES.txt"

echo "Installed DXMT $dxmt_version beside Wine's own Direct3D in $1"
