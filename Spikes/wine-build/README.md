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

## Patch 0002: mouse pointer messages

`patches/0002-win32u-emulate-pointer-messages-for-mouse.patch` makes the mouse work in recent Unity games, which switch to Windows pointer input (`EnableMouseInPointer`) and then ignore ordinary mouse messages. It is attachment 80323 on [Wine bug 53847](https://bugs.winehq.org/show_bug.cgi?id=53847), posted on 2026-02-05 as a trimmed version, for Wine 11.1, of the pointer emulation Rémi Bernon attached in 2022 (attachment 73717). It is used unchanged; Wine patches are LGPL like Wine. SHA 256 of the downloaded file: `f63b7ac058d89886d184c3a01632ada86405de2aa71018278807fbea90dee862`.

What it changes:

* `EnableMouseInPointer(TRUE)` now succeeds once per process and switches emulation on.
* While on, every mouse move, button and wheel message also sends the matching `WM_POINTER…` message to the window, and `GetPointerInfo` returns the latest pointer frame, kept in the thread's `ntuser_thread_info` (168 of the 496 bytes available, measured).
* Programs that never call `EnableMouseInPointer` behave exactly as before.

Known limits from the bug reports: dragging in at least one game (Gemporium) still fails. Not yet upstream; following the Wine bug rather than carrying our own variant (ADR 0005 patch rules).

## Patch 0003: Steam's web helper draws in process

`patches/0003-kernelbase-run-steam-web-helper-gpu-in-process.patch` makes Steam's sign in window and interface visible. Written by us on 2026-10-14 (roadmap item P3.1).

Why: Steam's interface is Chromium (CEF, `steamwebhelper.exe`). Chromium draws in a separate GPU process and hands the picture to a window owned by the browser process. Wine's Mac driver cannot draw into another process's window (`macdrv_surface_create DC for window … of other process: not implemented`; DXMT has the same limit), so the window stays black. Seen in Phase 0 with WineHQ 11.0, again on 2026-10-14 with our build and with WineHQ development 11.18. CrossOver 26.3's Wine 11.0 source has the same limit in its Mac driver.

What it changes: when a process starts `…\steamwebhelper.exe` and the command line has no `--type=` (so it is the browser itself, not one of its child processes), Wine appends `--in-process-gpu`, so Chromium does its GPU work inside the browser process. Wine logs `HACK: adding --in-process-gpu to …` each time. Nothing else is affected.

Why in Wine and not elsewhere: Steam ignores `-cef-in-process-gpu` on its own command line (checked in `webhelper.txt`), and replacing Steam's files would be overwritten by Steam's updates and would tamper with the client. A test with a wrapper around `steamwebhelper.exe` proved the cause first; the maintainer saw the sign in page.

The same applies to `SocialClubHelper.exe` (Rockstar's sign in, ADR 0021) and, since 2026-11-22, to `Paradox Launcher.exe`, the Electron launcher that Cities: Skylines and other Paradox games start: with its GPU work in a separate process its window stayed invisible, and starting it with `--in-process-gpu` by hand made it visible (2026-11-07).

Not suitable for upstream as it is, because it names programs; the real fix is cross process drawing in Wine's Mac driver. Kept as small as possible and logged until then (ADR 0005 patch rules).

## Patch 0004: a library folder searched before Wine's own

`patches/0004-ntdll-search-wine-dll-path-prepend-first.patch` adds a `WINEDLLPATH_PREPEND` setting: its folders are searched before Wine's own library folder, while `WINEDLLPATH` stays searched after it. Written by us on 2026-10-15 for D3DMetal (ADR 0014); the same idea as `1002-ntdll-d3dmetal-env.diff` in Gcenx's open source MacPorts recipe for Apple's toolkit Wine.

Since 2026-10-25 it also reads `WINEDLLPATH_PREPEND_PROGRAMS`, a `:` separated list of program file names: when it is set, the `WINEDLLPATH_PREPEND` folders are added (when the process learns its own name, before any library loads) only for programs on the list, so one launch can give D3DMetal to some programs and Wine's own libraries to others (ADR 0020). Runtimes built with it carry `share/susi/d3dmetal-per-program`, which tells Susi it can use this.

Why: Wine always found its own `d3d12.dll` and `dxgi.dll` first, so with `WINEDLLPATH` Apple's D3DMetal was never used (checked with the process's loaded libraries: MoltenVK, no `D3DMetal.framework`). Applies to standard Wine 11 and CrossOver 26.3 source alike.

## Patch 0005: launch options for named programs

`patches/0005-ntdll-add-arguments-to-named-programs.patch` adds a `WINE_PROGRAM_ARGUMENTS` setting: one `<program file name>=<option>` per line. When a Windows program starts another one whose file name is on the list, Wine adds the option to its command line, unless it is already there, and logs `HACK: adding …`. Written by us on 2026-12-24 (ADR 0029), so a game started by a store gets the options its profile lists.

It works in `NtCreateUserProcess`, which every way of starting a program goes through, 32 bit programs included, and reads the setting from the Mac side environment, which a launcher cannot drop by giving its games a new Windows environment. The program Susi starts itself is not changed, because Susi already sets its options. Built and tested on the source `wine-cx26.3-r5` uses; not yet tried on WineHQ source.

## CrossOver source builds

`build-wine.sh <work> <install> crossover` builds CodeWeavers' published CrossOver 26.3.0 source (Wine 11.0, LGPL, SHA 256 pinned) instead of WineHQ's. CrossOver's Wine already provides what patches 0001 (its own `macdrv_functions`) and 0002 (pointer messages) add, so those are skipped; 0003, 0004 and 0005 are applied. The install is marked with `share/susi/crossover`, which Susi uses for `WINEMSYNC` and the D3DMetal folder. Since 2026-10-25 (ADR 0021) a CrossOver build also builds CodeWeavers' MoltenVK from `sources/moltenvk` of the same archive (needs Xcode; `fetchDependencies` clones MoltenVK's own dependencies at pinned commits) instead of Khronos' release, and is marked `share/susi/vulkan-renderer`, so Susi keeps Wine's own Direct3D on its Vulkan renderer as CrossOver does. Older builds without that marker get `WINE_D3D_CONFIG=renderer=gl`, because Wine's Vulkan renderer needs geometry shaders that Khronos' MoltenVK lacks (it failed for Steam's window). Patch 0003 adds `--in-process-gpu` to `SocialClubHelper.exe` as well as Steam's web helper.

Since 2026-11-01 every build includes libinotify-kqueue (MIT), which gives Wine's server the Linux `inotify` folder watching interface on top of macOS `kqueue`, as CrossOver's own Wine does. Without it, Windows programs that wait for a file to change in a folder never hear about it; the Epic Games Launcher then fails every install with DP-06, because it waits for its folder preparation helper's reply file. `wineserver` gets an `@loader_path/../lib` search path so it finds `libinotify.0.dylib` beside Wine's other libraries.

## Video playback

Builds from the pinned source archive also build GLib and GStreamer from its `sources/glib` and `sources/gstreamer` folders (`video.sh`, ADR 0026), with only the plugins games need, and configure Wine `--with-gstreamer` so `winegstreamer` exists. Libraries go beside Wine's in `lib/`, plugins in `lib/gstreamer-1.0`; `video.sh` relocates the plugins to `@rpath` and strips the build folder from GStreamer's link flags. Susi points launches at that folder (`RuntimeKit/README.md`). Check a build with the `video-decode` fixture (`TestFixtures/README.md`). WineHQ source builds stay `--without-gstreamer`.

## Vulkan through MoltenVK

Vulkan is the graphics interface Red Dead Redemption 2 and other recent games use, and the base for later translation layers. macOS has no Vulkan; [MoltenVK](https://github.com/KhronosGroup/MoltenVK) implements it on Metal (ADR 0013, approved by the maintainer on 2026-10-15).

`build-wine.sh` downloads the official MoltenVK 1.4.2 macOS release (SHA 256 pinned), keeps only the Intel (`x86_64`) part of `libMoltenVK.dylib` with `lipo` (Wine runs as an Intel program under Rosetta 2), puts it beside the other libraries, and configures Wine `--with-vulkan`. Wine's configure finds no `libvulkan` on macOS and falls back to `libMoltenVK`, records its name (`@rpath/libMoltenVK.dylib`) and loads it at run time from the install's `lib` folder like FreeType. MoltenVK's licence is copied there as `MoltenVK-LICENSE`.

## Scripts

Shared helpers live in `Spikes/lib/common.sh`.

### `build-wine.sh`

```bash
Spikes/wine-build/build-wine.sh ~/Wine/build ~/Wine/wine-11.0-dxmt-exports
```

1. Downloads pinned source archives and stops if a checksum does not match:
   * Wine 11.0 from WineHQ (SHA 512 matches WineHQ's published `sha512sums.asc`).
   * FreeType 2.14.3 from SourceForge.
   * GMP 6.3.0 from gmplib.org (SHA 256 matches the published checksum).
   * Nettle 3.10.2 from the GNU mirror and GnuTLS 3.8.13 from gnupg.org.
   FreeType, Nettle and GnuTLS hashes were pinned on first download. Their release signatures could not be checked because GPG on the build Mac has no key server access (`dirmngr` missing); checking them is a follow up.
2. Builds the libraries Wine needs for Intel (`x86_64`), in order, into `<work>/deps`:
   * **FreeType**, for fonts.
   * **GMP**, then **Nettle**, then **GnuTLS**, for Windows encryption (`bcrypt`, `secur32`). Without GnuTLS, programs that use encryption fail or crash; the Superposition launcher crashed after 45 `no encryption support` errors (`docs/GAME_TESTS.md`). GnuTLS uses its own copies of libtasn1 and libunistring; optional parts (tools, documentation, p11 kit, IDN, compression, TPM) are off. GMP is built without hand written assembly, which keeps it independent of the CPU features Rosetta 2 offers.
   `pkg-config` is pointed only at `<work>/deps`, so the build can never pick up Homebrew's Apple Silicon libraries by mistake.
3. Makes every library relocatable: its install name becomes `@rpath/<name>`, references between them use `@rpath`, each gets an `@loader_path` run path, and each is signed ad hoc again because those edits invalidate the signature. Wine records these names at configure time and finds the libraries next to itself after installation.
4. Applies every patch in `patches/` in order to fresh Wine source.
5. Configures Wine with the same main settings as WineHQ's own macOS package (Gcenx `macports-wine`, `emulators/wine-stable/Portfile`): `--enable-archs=i386,x86_64`, Core Audio, FreeType, GnuTLS, no X11, macOS 14 minimum. Optional libraries we have not built for Intel yet are switched off: SDL, Vulkan, GStreamer, CUPS and others.
6. Builds with `make` and installs with `make install-lib`, then copies the libraries into the install's `lib` folder.

During the build, Wine runs its own font tool (`tools/sfnt2fon/sfnt2fon`), which loads FreeType from two folders above itself, the same relative place (`@loader_path/../../`) the installed Wine uses. In the source tree that is the top folder, so the script links the libraries there before building. Environment variables such as `DYLD_LIBRARY_PATH` cannot be used instead, because macOS removes them when running system tools like `make`.

Configure and make run under Rosetta 2 (`arch -x86_64`), so the build sees an Intel Mac and produces Intel binaries, which is what Wine on Apple Silicon needs today.

Requires: Rosetta 2, Xcode, MinGW w64 (`brew install mingw-w64`), GNU Bison 3 (`brew install bison`; macOS ships Bison 2.3, which is too old) and pkg-config (`brew install pkgconf`); builds from the pinned source archive also need Meson and Ninja (`brew install meson ninja`, or `pip install meson ninja`). The first build takes a long time.

### `install-dxmt.sh`

```bash
Spikes/wine-build/install-dxmt.sh ~/Wine/wine-11.0-dxmt-exports ~/Wine/build
```

Downloads DXMT v0.80 (SHA 256 pinned) and installs it **beside** Wine's own Direct3D, so the app can choose per game and per program:

* `winemetal.so` and the 64 bit and 32 bit `winemetal.dll` (DXMT's bridge to Metal) go into Wine's own `lib/wine` folders as builtin DLLs.
* DXMT's `d3d11`, `dxgi` and `d3d10core` go into `lib/dxmt/<architecture>/`, with the 16 byte `Wine builtin DLL` marker at offset 64 cleared. Wine reads that marker (`dlls/ntdll/loader.c`) to tell its own DLLs from ordinary ones, so without it these load as native DLLs.
* Wine's own `d3d11`, `dxgi` and `d3d10core` are left untouched as the default.

`RuntimeKit` then copies DXMT's DLLs into a prefix and sets `DllOverrides` before each launch.

## Results

On 2026-10-13 a clean run of `build-wine.sh` then `install-dxmt.sh` (14 minutes on an M5) produced a Wine with patches 0001 and 0002, GnuTLS and both Direct3D backends that passed the fixture, prefix, install and launch tests; it replaced the hand assembled build as the maintainer's runtime. Compiled files differ byte for byte between builds (embedded install paths and build IDs), so equivalence is checked by tests, not hashes.


On 2026-10-14 a clean run of both scripts with patches 0001 to 0003 (14 minutes, into `~/Wine/wine-11.0-clean-0003`) passed all seven fixtures (`make spike-wine`), the real Wine tests of RuntimeKit, PrefixKit, LaunchKit and LibraryFeature, and started Steam's web helper in process (`HACK: adding --in-process-gpu` logged, no separate GPU process). The maintainer's runtime `~/Wine/wine-11.0-dxmt-exports` got the same change by rebuilding only `kernelbase.dll` (x86_64 and i386) from the patched source; the previous files are kept as a backup.

Recorded in `docs/FEASIBILITY.md` section 3 and `Spikes/runtime-evaluation/README.md`.

## Licence notices

`notices/` holds licence texts that the downloaded parts do not carry themselves: DXMT v0.80 with LLVM 15.0.7, DXBCParser and NVAPI, and the libraries inside MoltenVK and GLib. `build-wine.sh` and `install-dxmt.sh` copy them, and the notices of Wine's own bundled libraries, into the runtime's `share/susi/licenses`.

`wine-cx26.3-r6` is `wine-cx26.3-r5` with these notices added; no program in it changed.
