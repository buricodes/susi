#!/bin/bash

set -euo pipefail

readonly wine_version="11.0"
readonly wine_url="https://dl.winehq.org/wine/source/11.0/wine-11.0.tar.xz"
readonly wine_sha512="a2c3db14f8cf0d19927466805c8f17c68ee7e93d1196d1162dd2279af497c21ec611a63f7a9de59953bbdfdb44c87d7bf55373c6533224a5d54e434c29428d1b"
readonly freetype_version="2.14.3"
readonly freetype_url="https://downloads.sourceforge.net/project/freetype/freetype2/2.14.3/freetype-2.14.3.tar.xz"
readonly freetype_sha256="36bc4f1cc413335368ee656c42afca65c5a3987e8768cc28cf11ba775e785a5f"
readonly deployment_target="14.0"

spike_dir="$(cd "$(dirname "$0")" && pwd)"
source "$spike_dir/../lib/common.sh"

[ "$#" -eq 2 ] || fail "Usage: $0 <work directory> <install directory>"
[ "$(/usr/bin/uname -m)" = "arm64" ] || fail "This script targets Apple Silicon Macs."
/usr/bin/arch -x86_64 /usr/bin/true 2>/dev/null || fail "Rosetta 2 is required: softwareupdate --install-rosetta"
command -v x86_64-w64-mingw32-gcc >/dev/null || fail "MinGW w64 is required: brew install mingw-w64"
bison="$(brew --prefix bison 2>/dev/null)/bin/bison"
[ -x "$bison" ] || fail "GNU Bison is required: brew install bison"

/bin/mkdir -p "$1" "$2"
work_dir="$(cd "$1" && pwd)"
install_dir="$(cd "$2" && pwd)"
deps_dir="$work_dir/deps"
jobs="$(/usr/sbin/sysctl -n hw.ncpu)"

export MACOSX_DEPLOYMENT_TARGET="$deployment_target"

fresh_extract() {
  local archive="$1" directory="$2"
  /bin/rm -rf "$directory"
  /usr/bin/tar -xJf "$archive" -C "$work_dir"
}

run_intel() {
  /usr/bin/arch -x86_64 "$@"
}

build_freetype() {
  local archive="$1" source_dir="$work_dir/freetype-$freetype_version"
  fresh_extract "$archive" "$source_dir"
  (
    cd "$source_dir"
    run_intel ./configure --prefix="$deps_dir" --disable-static \
      --without-zlib --without-bzip2 --without-png --without-harfbuzz --without-brotli \
      CC="clang -arch x86_64"
    run_intel make -j "$jobs"
    run_intel make install
  )
  /usr/bin/install_name_tool -id "@rpath/libfreetype.6.dylib" "$deps_dir/lib/libfreetype.6.dylib"
}

build_wine() {
  local archive="$1" source_dir="$work_dir/wine-$wine_version"
  fresh_extract "$archive" "$source_dir"
  local patch
  for patch in "$spike_dir"/patches/*.patch; do
    /usr/bin/patch -d "$source_dir" -p1 --forward --quiet <"$patch"
  done
  /bin/ln -s "$deps_dir/lib/libfreetype.6.dylib" "$source_dir/libfreetype.6.dylib"
  (
    cd "$source_dir"
    run_intel ./configure --prefix="$install_dir" \
      --enable-archs=i386,x86_64 \
      --disable-tests --disable-winebth_sys --disable-winemenubuilder \
      --with-coreaudio --with-freetype --with-pthread \
      --without-alsa --without-capi --without-cups --without-dbus --without-ffmpeg \
      --without-fontconfig --without-gettext --without-gettextpo --without-gphoto \
      --without-gnutls --without-gssapi --without-gstreamer --without-inotify \
      --without-krb5 --without-netapi --without-opencl --without-oss --without-pcap \
      --without-pcsclite --without-pulse --without-sane --without-sdl --without-udev \
      --without-usb --without-v4l2 --without-vulkan --without-wayland --without-x \
      BISON="$bison" \
      CC="clang -arch x86_64" \
      CROSSCFLAGS="-O2" \
      FREETYPE_CFLAGS="-I$deps_dir/include/freetype2" \
      FREETYPE_LIBS="-L$deps_dir/lib -lfreetype" \
      LDFLAGS="-Wl,-rpath,@loader_path/../../"
    run_intel make -j "$jobs"
    run_intel make install-lib
  )
  /bin/cp "$deps_dir/lib/libfreetype.6.dylib" "$install_dir/lib/"
}

freetype_archive="$(download_verified "$freetype_url" 256 "$freetype_sha256" "$work_dir")"
wine_archive="$(download_verified "$wine_url" 512 "$wine_sha512" "$work_dir")"
build_freetype "$freetype_archive"
build_wine "$wine_archive"

echo
echo "Built $("$install_dir/bin/wine" --version) in $install_dir"
