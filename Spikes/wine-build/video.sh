readonly video_plugin_options=(
  -Dgst-plugins-base:app=enabled
  -Dgst-plugins-base:audioconvert=enabled
  -Dgst-plugins-base:audioresample=enabled
  -Dgst-plugins-base:playback=enabled
  -Dgst-plugins-base:typefind=enabled
  -Dgst-plugins-base:videoconvertscale=enabled
  -Dgst-plugins-base:gl=enabled
  -Dgst-plugins-base:gl_api=opengl
  -Dgst-plugins-base:gl_platform=cgl
  -Dgst-plugins-base:gl_winsys=cocoa
  -Dgst-plugins-good:audioparsers=enabled
  -Dgst-plugins-good:avi=enabled
  -Dgst-plugins-good:deinterlace=enabled
  -Dgst-plugins-good:id3demux=enabled
  -Dgst-plugins-good:isomp4=enabled
  -Dgst-plugins-good:videofilter=enabled
  -Dgst-plugins-good:wavparse=enabled
  -Dgst-plugins-bad:gl=enabled
  -Dgst-plugins-bad:applemedia=enabled
  -Dgst-plugins-bad:videoparsers=enabled
  -Dgst-plugins-ugly:asfdemux=enabled
)
readonly video_pkg_config_modules=(gstreamer-1.0 gstreamer-video-1.0 gstreamer-audio-1.0 gstreamer-tag-1.0)

require_video_tools() {
  command -v meson >/dev/null || fail "Meson is required for video playback: brew install meson"
  command -v ninja >/dev/null || fail "Ninja is required for video playback: brew install ninja"
}

video_meson() {
  local source_dir="$1" build_dir="$2"
  shift 2
  run_intel env CC="clang -arch x86_64" CXX="clang++ -arch x86_64" OBJC="clang -arch x86_64" \
    PATH="$deps_dir/bin:$PATH" meson setup "$build_dir" "$source_dir" --prefix="$deps_dir" \
    --buildtype=release -Ddefault_library=shared "$@"
  run_intel env PATH="$deps_dir/bin:$PATH" ninja -C "$build_dir" install
}

build_video_libraries() {
  local unpacked="$work_dir/video"
  /bin/rm -rf "$unpacked"
  /bin/mkdir -p "$unpacked"
  /usr/bin/tar -xzf "$1" -C "$unpacked" sources/glib sources/gstreamer
  /bin/rmdir "$unpacked/sources/glib/subprojects/gvdb"
  video_meson "$unpacked/sources/glib" "$unpacked/build-glib" \
    -Dtests=false -Dnls=disabled -Dman=false -Dgtk_doc=false -Dsysprof=disabled -Dselinux=disabled \
    -Dxattr=false -Dlibmount=disabled -Ddtrace=false -Dsystemtap=false -Dlibelf=disabled
  video_meson "$unpacked/sources/gstreamer" "$unpacked/build-gstreamer" \
    -Dauto_features=disabled -Dbase=enabled -Dgood=enabled -Dbad=enabled -Dugly=enabled -Dlibav=disabled \
    -Dgpl=disabled -Dtests=disabled -Dtools=disabled -Dexamples=disabled -Dintrospection=disabled \
    -Dnls=disabled -Dorc=disabled -Ddoc=disabled -Dgtk_doc=disabled -Dpython=disabled -Ddevtools=disabled \
    -Dges=disabled -Drtsp_server=disabled "${video_plugin_options[@]}"
}

video_configure_flags() {
  local cflags libs
  cflags="$(pkg-config --cflags "${video_pkg_config_modules[@]}")"
  libs="$(pkg-config --libs "${video_pkg_config_modules[@]}" | /usr/bin/sed 's/-Wl,-rpath,[^ ]*//g')"
  echo "--with-gstreamer"
  echo "GSTREAMER_CFLAGS=$cflags"
  echo "GSTREAMER_LIBS=$libs"
}

relocate_video_plugins() {
  local plugin reference
  for plugin in "$deps_dir"/lib/gstreamer-1.0/*.dylib; do
    /usr/bin/install_name_tool -id "@rpath/gstreamer-1.0/$(/usr/bin/basename "$plugin")" "$plugin"
    for reference in $(/usr/bin/otool -L "$plugin" | /usr/bin/awk -v deps="$deps_dir/lib/" 'index($1, deps) == 1 {print $1}'); do
      /usr/bin/install_name_tool -change "$reference" "@rpath/$(/usr/bin/basename "$reference")" "$plugin"
    done
    /usr/bin/install_name_tool -add_rpath "@loader_path/.." "$plugin" 2>/dev/null || true
    /usr/bin/codesign --force --sign - "$plugin"
  done
}

install_video_plugins() {
  /bin/mkdir -p "$install_dir/lib/gstreamer-1.0"
  /bin/cp -a "$deps_dir"/lib/gstreamer-1.0/*.dylib "$install_dir/lib/gstreamer-1.0/"
}

copy_video_notices() {
  local notices="$1" unpacked="$work_dir/video/sources"
  /bin/cp "$unpacked/glib/COPYING" "$notices/glib-COPYING"
  /bin/cp "$unpacked/gstreamer/subprojects/gstreamer/COPYING" "$notices/gstreamer-COPYING"
  /bin/cp "$unpacked/glib/subprojects/pcre2-"*/LICENCE "$notices/pcre2-LICENCE"
  /bin/cp "$work_dir/$(source_name "$libffi_url")/LICENSE" "$notices/libffi-LICENSE"
  /bin/cp "$unpacked/glib/subprojects/proxy-libintl/COPYING" "$notices/proxy-libintl-COPYING"
}
