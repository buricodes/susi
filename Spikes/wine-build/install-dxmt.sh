#!/bin/bash

set -euo pipefail

readonly dxmt_version="v0.80"
readonly dxmt_url="https://github.com/3Shain/dxmt/releases/download/v0.80/dxmt-v0.80-builtin.tar.gz"
readonly dxmt_sha256="8f260e36b5739e68f3bad613381441385c4dc7b85b78ba8de653d5a6a264529d"
readonly windows_dlls=(d3d10core d3d11 dxgi winemetal)

spike_dir="$(cd "$(dirname "$0")" && pwd)"
source "$spike_dir/../lib/common.sh"

[ "$#" -eq 2 ] || fail "Usage: $0 <wine install directory> <work directory>"
wine_lib_dir="$1/lib/wine"
[ -d "$wine_lib_dir/x86_64-unix" ] || fail "Not a Wine install directory: $1"
/bin/mkdir -p "$2"
work_dir="$(cd "$2" && pwd)"

archive="$(download_verified "$dxmt_url" 256 "$dxmt_sha256" "$work_dir")"
extract_dir="$work_dir/dxmt-$dxmt_version"
/bin/rm -rf "$extract_dir"
/bin/mkdir -p "$extract_dir"
/usr/bin/tar -xzf "$archive" -C "$extract_dir"
release_dir="$extract_dir/$dxmt_version"

/bin/cp "$release_dir/x86_64-unix/winemetal.so" "$wine_lib_dir/x86_64-unix/"
for dll in "${windows_dlls[@]}"; do
  /bin/cp "$release_dir/x86_64-windows/$dll.dll" "$wine_lib_dir/x86_64-windows/"
  /bin/cp "$release_dir/i386-windows/$dll.dll" "$wine_lib_dir/i386-windows/"
done

echo "Installed DXMT $dxmt_version into $1"
