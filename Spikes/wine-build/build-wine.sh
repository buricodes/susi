#!/bin/bash

set -euo pipefail

readonly wine_url="https://dl.winehq.org/wine/source/11.0/wine-11.0.tar.xz"
readonly wine_sha512="a2c3db14f8cf0d19927466805c8f17c68ee7e93d1196d1162dd2279af497c21ec611a63f7a9de59953bbdfdb44c87d7bf55373c6533224a5d54e434c29428d1b"
readonly freetype_url="https://downloads.sourceforge.net/project/freetype/freetype2/2.14.3/freetype-2.14.3.tar.xz"
readonly freetype_sha256="36bc4f1cc413335368ee656c42afca65c5a3987e8768cc28cf11ba775e785a5f"
readonly gmp_url="https://gmplib.org/download/gmp/gmp-6.3.0.tar.xz"
readonly gmp_sha256="a3c2b80201b89e68616f4ad30bc66aee4927c3ce50e33929ca819d5c43538898"
readonly nettle_url="https://ftp.gnu.org/gnu/nettle/nettle-3.10.2.tar.gz"
readonly nettle_sha256="fe9ff51cb1f2abb5e65a6b8c10a92da0ab5ab6eaf26e7fc2b675c45f1fb519b5"
readonly gnutls_url="https://www.gnupg.org/ftp/gcrypt/gnutls/v3.8/gnutls-3.8.13.tar.xz"
readonly gnutls_sha256="ffed8ec1bf09c2426d4f14aae377de4753b53e537d685e604e99a8b16ca9c97e"
readonly libinotify_url="https://github.com/libinotify-kqueue/libinotify-kqueue/releases/download/20240724/libinotify-20240724.tar.gz"
readonly libinotify_sha256="5cc3fb7af407b17b7daa871cc98bb882716c4b5c296fadfb66bfe86c37cc599c"
readonly libffi_url="https://github.com/libffi/libffi/releases/download/v3.4.6/libffi-3.4.6.tar.gz"
readonly libffi_sha256="b0dea9df23c863a7a50e825440f3ebffabd65df1497108e5d437747843895a4e"
readonly crossover_url="https://media.codeweavers.com/pub/crossover/source/crossover-sources-26.3.0.tar.gz"
readonly crossover_sha256="ac99c8ca4b3848f3e81784135f023df266b61c2345726ea55a50b3e030dd6872"
readonly crossover_has_patches=(0001 0002)
readonly moltenvk_url="https://github.com/KhronosGroup/MoltenVK/releases/download/v1.4.2/MoltenVK-macos.tar"
readonly moltenvk_sha256="f95765a6229cb7b915990a2890ce12ebe36a730b021545d3d52ae69ce4c4024e"
readonly deployment_target="14.0"

spike_dir="$(cd "$(dirname "$0")" && pwd)"
source "$spike_dir/../lib/common.sh"
source "$spike_dir/video.sh"

[ "$#" -eq 2 ] || [ "$#" -eq 3 ] || fail "Usage: $0 <work directory> <install directory> [winehq|crossover]"
source_kind="${3:-winehq}"
[ "$source_kind" = "winehq" ] || [ "$source_kind" = "crossover" ] || fail "Source must be winehq or crossover"
[ "$(/usr/bin/uname -m)" = "arm64" ] || fail "This script targets Apple Silicon Macs."
/usr/bin/arch -x86_64 /usr/bin/true 2>/dev/null || fail "Rosetta 2 is required: softwareupdate --install-rosetta"
command -v x86_64-w64-mingw32-gcc >/dev/null || fail "MinGW w64 is required: brew install mingw-w64"
command -v pkg-config >/dev/null || fail "pkg-config is required: brew install pkgconf"
bison="$(brew --prefix bison 2>/dev/null)/bin/bison"
[ -x "$bison" ] || fail "GNU Bison is required: brew install bison"
[ "$source_kind" = "winehq" ] || require_video_tools

/bin/mkdir -p "$1" "$2"
work_dir="$(cd "$1" && pwd)"
install_dir="$(cd "$2" && pwd)"
deps_dir="$work_dir/deps"
jobs="$(/usr/sbin/sysctl -n hw.ncpu)"

export MACOSX_DEPLOYMENT_TARGET="$deployment_target"
export PKG_CONFIG_LIBDIR="$deps_dir/lib/pkgconfig"
export PKG_CONFIG_PATH=""

run_intel() {
  /usr/bin/arch -x86_64 "$@"
}

fresh_source() {
  local archive="$1"
  local name
  name="$(/usr/bin/basename "$archive")"
  name="${name%.tar.*}"
  /bin/rm -rf "${work_dir:?}/$name"
  /usr/bin/tar -xf "$archive" -C "$work_dir"
  echo "$work_dir/$name"
}

build_library() {
  local archive="$1"
  shift
  local source_dir
  source_dir="$(fresh_source "$archive")"
  (
    cd "$source_dir"
    run_intel ./configure --prefix="$deps_dir" --disable-static "$@" \
      CC="clang -arch x86_64" CPPFLAGS="-I$deps_dir/include" LDFLAGS="-L$deps_dir/lib"
    run_intel make -j "$jobs"
    run_intel make install
  )
}

make_relocatable() {
  local library reference
  for library in "$deps_dir"/lib/*.dylib; do
    [ -L "$library" ] && continue
    /usr/bin/install_name_tool -id "@rpath/$(/usr/bin/basename "$library")" "$library"
    for reference in $(/usr/bin/otool -L "$library" | /usr/bin/awk -v deps="$deps_dir/lib/" 'index($1, deps) == 1 {print $1}'); do
      /usr/bin/install_name_tool -change "$reference" "@rpath/$(/usr/bin/basename "$reference")" "$library"
    done
    /usr/bin/install_name_tool -add_rpath "@loader_path" "$library" 2>/dev/null || true
    /usr/bin/codesign --force --sign - "$library"
  done
}

add_moltenvk() {
  local unpacked="$work_dir/moltenvk"
  /bin/rm -rf "$unpacked"
  /bin/mkdir -p "$unpacked"
  /usr/bin/tar -xf "$1" -C "$unpacked"
  /usr/bin/lipo "$unpacked/MoltenVK/MoltenVK/dynamic/dylib/macOS/libMoltenVK.dylib" -thin x86_64 \
    -output "$deps_dir/lib/libMoltenVK.dylib"
  /bin/cp "$unpacked/MoltenVK/LICENSE" "$deps_dir/MoltenVK-LICENSE"
}

add_codeweavers_moltenvk() {
  local unpacked="$work_dir/crossover-moltenvk"
  local source_dir="$unpacked/sources/moltenvk"
  /bin/rm -rf "$unpacked"
  /bin/mkdir -p "$unpacked"
  /usr/bin/tar -xzf "$1" -C "$unpacked" sources/moltenvk
  /bin/mv "$source_dir/External/SPIRV-Cross" "$unpacked/SPIRV-Cross"
  (
    cd "$source_dir"
    ./fetchDependencies --macos --spirv-cross-root "$unpacked/SPIRV-Cross"
    /usr/bin/make macos
  )
  /usr/bin/lipo "$source_dir/Package/Release/MoltenVK/dynamic/dylib/macOS/libMoltenVK.dylib" -thin x86_64 \
    -output "$deps_dir/lib/libMoltenVK.dylib"
  /bin/cp "$source_dir/LICENSE" "$deps_dir/MoltenVK-LICENSE"
}

build_dependencies() {
  /bin/rm -rf "$deps_dir"
  build_library "$1" --without-zlib --without-bzip2 --without-png --without-harfbuzz --without-brotli
  build_library "$2" --disable-assembly
  build_library "$3" --disable-documentation --disable-openssl
  build_library "$4" --with-included-unistring --with-included-libtasn1 --without-p11-kit --without-idn \
    --without-zstd --without-brotli --without-tpm --without-tpm2 --disable-doc --disable-tests --disable-tools \
    --disable-cxx --disable-guile --disable-nls
  build_library "$7" ac_cv_func_fdclosedir=no
  if [ "$source_kind" = "crossover" ]; then
    add_codeweavers_moltenvk "$6"
    build_library "$8" --disable-docs --disable-multi-os-directory
    build_video_libraries "$6"
  else
    add_moltenvk "$5"
  fi
  make_relocatable
  [ "$source_kind" = "winehq" ] || relocate_video_plugins
}

wine_source() {
  if [ "$source_kind" = "winehq" ]; then
    fresh_source "$1"
    return
  fi
  local unpacked="$work_dir/crossover-wine"
  /bin/rm -rf "$unpacked"
  /bin/mkdir -p "$unpacked"
  /usr/bin/tar -xzf "$1" -C "$unpacked" sources/wine
  echo "$unpacked/sources/wine"
}

needs_patch() {
  local number
  number="$(/usr/bin/basename "$1" | /usr/bin/cut -c1-4)"
  [ "$source_kind" = "winehq" ] || [[ ! " ${crossover_has_patches[*]} " == *" $number "* ]]
}

source_name() {
  local name
  name="$(/usr/bin/basename "$1")"
  echo "${name%.tar.*}"
}

copy_wine_library_notices() {
  local wine_source="$1" notices="$2" notice library
  while IFS= read -r notice; do
    library="${notice#"$wine_source/libs/"}"
    /bin/cp "$notice" "$notices/wine-libs-${library//\//-}"
  done < <(/usr/bin/find "$wine_source/libs" -maxdepth 2 -type f \( -iname "LICENSE*" -o -iname "COPYING*" -o -iname "COPYRIGHT*" \))
}

copy_notices() {
  local wine_source="$1" wine_origin="$2" notices="$install_dir/share/susi/licenses" patch
  /bin/mkdir -p "$notices"
  /bin/cp "$wine_source/LICENSE" "$notices/wine-LICENSE"
  /bin/cp "$wine_source/COPYING.LIB" "$notices/wine-COPYING.LIB"
  /bin/cp "$work_dir/$(source_name "$freetype_url")/LICENSE.TXT" "$notices/freetype-LICENSE.TXT"
  /bin/cp "$work_dir/$(source_name "$freetype_url")/docs/FTL.TXT" "$notices/freetype-FTL.TXT"
  /bin/cp "$work_dir/$(source_name "$gnutls_url")/COPYING.LESSERv2" "$notices/gnutls-COPYING.LESSERv2"
  /bin/cp "$work_dir/$(source_name "$nettle_url")/COPYING.LESSERv3" "$notices/nettle-COPYING.LESSERv3"
  /bin/cp "$work_dir/$(source_name "$gmp_url")/COPYING.LESSERv3" "$notices/gmp-COPYING.LESSERv3"
  /bin/cp "$work_dir/$(source_name "$gmp_url")/COPYINGv3" "$notices/GPLv3-required-by-LGPLv3.txt"
  /bin/cp "$deps_dir/MoltenVK-LICENSE" "$notices/moltenvk-LICENSE"
  /bin/cp "$work_dir/$(source_name "$libinotify_url")/LICENSE" "$notices/libinotify-LICENSE"
  copy_wine_library_notices "$wine_source" "$notices"
  [ "$source_kind" = "winehq" ] || /bin/cp "$spike_dir"/notices/moltenvk-* "$spike_dir"/notices/glib-gvdb-COPYING "$notices/"
  {
    echo "Corresponding source for this Wine runtime"
    echo
    echo "Wine: $wine_origin"
    for patch in "$spike_dir"/patches/*.patch; do
      needs_patch "$patch" && echo "  with patch $(/usr/bin/basename "$patch") (Susi repository, Spikes/wine-build/patches)"
    done
    echo "FreeType: $freetype_url (SHA 256 $freetype_sha256)"
    echo "GnuTLS, with libtasn1 and libunistring: $gnutls_url (SHA 256 $gnutls_sha256)"
    echo "Nettle: $nettle_url (SHA 256 $nettle_sha256)"
    echo "GMP: $gmp_url (SHA 256 $gmp_sha256)"
    echo "libinotify-kqueue: $libinotify_url (SHA 256 $libinotify_sha256)"
    if [ "$source_kind" = "crossover" ]; then
      echo "MoltenVK: CodeWeavers' fork in sources/moltenvk of $crossover_url, with its sources/moltenvk/External/SPIRV-Cross and the dependency revisions in its ExternalRevisions"
      echo "GLib and GStreamer: sources/glib and sources/gstreamer of $crossover_url, with the PCRE2, proxy-libintl and gvdb versions pinned in their subprojects/*.wrap files"
      echo "libffi: $libffi_url (SHA 256 $libffi_sha256)"
    else
      echo "MoltenVK: $moltenvk_url (SHA 256 $moltenvk_sha256)"
    fi
  } >"$notices/SOURCES.txt"
}

build_wine() {
  local source_dir
  source_dir="$(wine_source "$1")"
  local patch
  for patch in "$spike_dir"/patches/*.patch; do
    needs_patch "$patch" || continue
    /usr/bin/patch -d "$source_dir" -p1 --forward --quiet <"$patch"
  done
  /bin/ln -s "$deps_dir"/lib/*.dylib "$source_dir/"
  local video_flags=(--without-gstreamer) flag
  if [ "$source_kind" = "crossover" ]; then
    video_flags=()
    while IFS= read -r flag; do
      video_flags+=("$flag")
    done < <(video_configure_flags)
  fi
  (
    cd "$source_dir"
    run_intel ./configure --prefix="$install_dir" \
      --enable-archs=i386,x86_64 \
      --disable-tests --disable-winebth_sys --disable-winemenubuilder \
      --with-coreaudio --with-freetype --with-gnutls --with-pthread \
      --without-alsa --without-capi --without-cups --without-dbus --without-ffmpeg \
      --without-fontconfig --without-gettext --without-gettextpo --without-gphoto \
      --without-gssapi --with-inotify "${video_flags[@]}" \
      --without-krb5 --without-netapi --without-opencl --without-oss --without-pcap \
      --without-pcsclite --without-pulse --without-sane --without-sdl --without-udev \
      --without-usb --without-v4l2 --with-vulkan --without-wayland --without-x \
      BISON="$bison" \
      CC="clang -arch x86_64" \
      CROSSCFLAGS="-O2" \
      FREETYPE_CFLAGS="-I$deps_dir/include/freetype2" \
      FREETYPE_LIBS="-L$deps_dir/lib -lfreetype" \
      GNUTLS_CFLAGS="-I$deps_dir/include" \
      GNUTLS_LIBS="-L$deps_dir/lib -lgnutls" \
      INOTIFY_CFLAGS="-I$deps_dir/include" \
      INOTIFY_LIBS="-L$deps_dir/lib -linotify" \
      LDFLAGS="-L$deps_dir/lib -Wl,-rpath,@loader_path/../../"
    run_intel make -j "$jobs"
    run_intel make install-lib
  )
  /bin/cp -a "$deps_dir"/lib/*.dylib "$install_dir/lib/"
  /bin/cp "$deps_dir/MoltenVK-LICENSE" "$install_dir/lib/"
  /bin/mkdir -p "$install_dir/share/susi"
  /usr/bin/touch "$install_dir/share/susi/d3dmetal-per-program"
  /usr/bin/install_name_tool -add_rpath "@loader_path/../lib" "$install_dir/bin/wineserver"
  /usr/bin/codesign --force --sign - "$install_dir/bin/wineserver"
  if [ "$source_kind" = "crossover" ]; then
    /bin/mkdir -p "$install_dir/share/susi"
    /usr/bin/touch "$install_dir/share/susi/crossover" "$install_dir/share/susi/vulkan-renderer"
    install_video_plugins
    copy_notices "$source_dir" "$crossover_url (SHA 256 $crossover_sha256)"
    copy_video_notices "$install_dir/share/susi/licenses"
  else
    copy_notices "$source_dir" "$wine_url (SHA 512 $wine_sha512)"
  fi
}

if [ "$source_kind" = "winehq" ]; then
  wine_archive="$(download_verified "$wine_url" 512 "$wine_sha512" "$work_dir")"
else
  wine_archive="$(download_verified "$crossover_url" 256 "$crossover_sha256" "$work_dir")"
fi
build_dependencies \
  "$(download_verified "$freetype_url" 256 "$freetype_sha256" "$work_dir")" \
  "$(download_verified "$gmp_url" 256 "$gmp_sha256" "$work_dir")" \
  "$(download_verified "$nettle_url" 256 "$nettle_sha256" "$work_dir")" \
  "$(download_verified "$gnutls_url" 256 "$gnutls_sha256" "$work_dir")" \
  "$(download_verified "$moltenvk_url" 256 "$moltenvk_sha256" "$work_dir")" \
  "$wine_archive" \
  "$(download_verified "$libinotify_url" 256 "$libinotify_sha256" "$work_dir")" \
  "$(download_verified "$libffi_url" 256 "$libffi_sha256" "$work_dir")"
build_wine "$wine_archive"

echo
echo "Built $("$install_dir/bin/wine" --version) in $install_dir"
