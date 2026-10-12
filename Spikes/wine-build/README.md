# Wine build spike (roadmap item P0.4)

Builds Wine ourselves so that DXMT can draw with Direct3D 11. Throwaway spike code (`docs/APPROACH.md` section 3.4).

## Why

The WineHQ macOS build reaches Direct3D feature level 11_0 with DXMT, then DXMT aborts with `Failed to create metal view` because Wine's Mac driver hides the functions DXMT needs (`docs/FEASIBILITY.md` section 3). No current, self contained Wine build with those functions exists, so we build one. A runtime we build ourselves is also the only kind we could later sign and notarise.

## The patch

`patches/0001-winemac-expose-metal-view-functions-for-dxmt.patch` adds one file, `dlls/winemac.drv/dxmt.c`, and lists it in that folder's `Makefile.in`. Nothing else in Wine changes.

DXMT looks up a table of Mac driver functions called `macdrv_functions` at run time, the way CrossOver provides it. The patch exports that table.

The table cannot simply point at Wine's own `get_win_data`. DXMT reads the window data with CrossOver's older layout (`hwnd`, `cocoa_window`, `cocoa_view`, `client_cocoa_view`), while Wine 11 replaced the two view fields with a single `client_view` followed by other data. Reading Wine 11's structure with DXMT's layout would read garbage. So the patch adds a small adapter: it locks Wine's window data, copies the fields into a structure with the layout DXMT expects (both view fields set to `client_view`), and unlocks and frees it when DXMT releases it.

Wine 11 also leaves a window's drawable client view empty until a graphics surface is created for it (Vulkan and OpenGL create one; a plain window does not). DXMT needs that view, so before handing over the window data the adapter creates one with Wine's own `macdrv_client_surface_create` if it is missing. That surface is never released, a small leak per window that is acceptable for a spike but must be fixed before any real use.

Functions in the table that Wine 11 does not have (`init_display_devices`, `on_main_thread`) are left empty; DXMT does not call them.

## Scripts

Shared helpers (`fail`, `download_verified`) live in `common.sh`.

### `build-wine.sh`

```bash
Spikes/wine-build/build-wine.sh ~/Wine/build ~/Wine/wine-11.0-dxmt-exports
```

1. Downloads pinned source archives and stops if a checksum does not match:
   * Wine 11.0 from WineHQ (SHA 512 matches WineHQ's published `sha512sums.asc`).
   * FreeType 2.14.3 from SourceForge (SHA 256 pinned on first download; not yet checked against a signature).
2. Builds FreeType for Intel (`x86_64`), without optional extras, and renames its library to `@rpath/libfreetype.6.dylib` so Wine finds it next to itself.
3. Applies every patch in `patches/` in order to fresh Wine source.
4. Configures Wine with the same main settings as WineHQ's own macOS package (Gcenx `macports-wine`, `emulators/wine-stable/Portfile`): `--enable-archs=i386,x86_64`, Core Audio, FreeType, no X11, macOS 14 minimum. Optional libraries we have not built for Intel yet are switched off: GnuTLS, SDL, Vulkan, GStreamer, CUPS and others.
5. Builds with `make` and installs with `make install-lib`, then copies FreeType in.

During the build, Wine runs its own font tool (`tools/sfnt2fon/sfnt2fon`), which loads FreeType from two folders above itself, the same relative place (`@loader_path/../../`) the installed Wine uses. In the source tree that is the top folder, so the script links FreeType there before building. Environment variables such as `DYLD_LIBRARY_PATH` cannot be used instead, because macOS removes them when running system tools like `make`.

Configure and make run under Rosetta 2 (`arch -x86_64`), so the build sees an Intel Mac and produces Intel binaries, which is what Wine on Apple Silicon needs today.

Requires: Rosetta 2, Xcode, MinGW w64 (`brew install mingw-w64`) and GNU Bison 3 (`brew install bison`; macOS ships Bison 2.3, which is too old). The first build takes a long time.

### `install-dxmt.sh`

```bash
Spikes/wine-build/install-dxmt.sh ~/Wine/wine-11.0-dxmt-exports ~/Wine/build
```

Downloads DXMT v0.80 (SHA 256 pinned), then copies `winemetal.so` and the 64 bit and 32 bit `d3d10core`, `d3d11`, `dxgi` and `winemetal` DLLs into the Wine install, as DXMT's installation guide describes for its `builtin` release.

## Results

Recorded in `docs/FEASIBILITY.md` section 3 and `Spikes/runtime-evaluation/README.md`.
