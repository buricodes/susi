# Game tests (Phase 2)

Candidates and results for the first gaming MVP (`docs/ROADMAP.md` Phase 2). The protocol is `docs/TESTING.md` section 2.1; formal JSON test records are in `test-records/` (one per tested configuration); these notes keep the fuller story behind them.

Rules for candidates (`docs/LICENSING.md`, `CLAUDE.md` golden rule 2):

* Free from the developer's official site, or bought by the maintainer. Never a copy of someone else's purchase.
* No anti cheat, no store launcher (Epic, Ubisoft, EA) and no DRM, until those phases.
* Direct3D 9 to 11 (ADR 0008). Direct3D 12 only titles are out of scope for now.

## Candidates (P2.1)

| Title | Source | Graphics | Kind | Status |
|---|---|---|---|---|
| Unigine Superposition (free edition) | Unigine, official site | Direct3D 11, OpenGL | Benchmark, installer | **Runs end to end through the app**: launcher on wined3d, benchmark on DXMT; about 60 to 65 FPS at 1080p Medium, 160 to 170 FPS at 720p Low (see results) |
| Unigine Heaven 4.0 | Unigine, official site (free, EULA allows evaluation use) | Direct3D 9, Direct3D 11, OpenGL, **32 bit** | Benchmark, Inno Setup installer | **Partially working** through the app, 2026-10-14: full benchmark, score 1044, 41.4 FPS average at 1280 x 720 medium (record `test-records/unigine-heaven/2026-10-14.json`) |
| Unigine Valley 1.0 | Unigine, official site (free, EULA allows evaluation use) | Direct3D 9, Direct3D 11, OpenGL, **32 bit** | Benchmark, Inno Setup installer | **Partially working** through the app, 2026-10-14, sound off: just under 40 FPS with drops; 1 to 3 FPS with sound on (record `test-records/unigine-valley/2026-10-14.json`) |
| A Game About Literally Doing Your Taxes | itch.io (free) | Direct3D 11, Unity 2018.2, **32 bit** | Game, zip | **Hangs or crashes** (32 bit, see results) |
| people watching (v0.7, 5 Oct 2026) | itch.io, Octopi with Hats (name your own price) | Direct3D 11, recent Unity, 64 bit | Game, zip | **Playable** with patch 0002: graphics, mouse and sound work, smooth; keyboard not tried (see results) |
| Supermarket Together | Steam (free) | Direct3D 11, Unity 2023.2, 64 bit | Game, Steam | **Starts through Steam in Susi with DXMT**, 2026-10-15; play test still to do (see results) |
| More small free Unity games | itch.io, developers' pages | Usually Direct3D 11 | Games, zip | To be chosen: **prefer 64 bit** |
| Older freeware game | Official site | Direct3D 9 | Game | To be chosen |

## Checklist per title

Adapted from `docs/TESTING.md` section 2.1. Benchmarks have no saves, so steps 5 and 6 become "run the benchmark scene to the end".

1. Configuration: Mac, macOS, runtime and version, graphics backend, title version, source and file hash.
2. Fresh Windows environment created by the app.
3. Installed or added through the app.
4. Launched from the app; time to first menu or scene.
5. Played or benchmark run for a defined period.
6. Relaunched (and save loaded, for games).
7. Input, audio, windowed and full screen, switching apps, clean exit.
8. Performance observations (frame rate if shown, stutter).
9. Redacted logs kept from the app's Logs folder.

## Results

### Unigine Superposition 1.1, 2026-10-13

* File: `Unigine_Superposition-1.1.exe`, 1.34 GB, 32 bit PE, Inno Setup 5.5.7 installer.
* Steps 1 to 2 passed: the app created a fresh environment and started the installer, which showed its window and began "Installing UNIGINE Superposition Benchmark.".
* Step 3 failed: the installer crashed while installing (`err:virtual:virtual_setup_exception stack overflow … addr 0x0`). The app reported "The installer did not finish successfully" and removed the environment, as designed (FR-INS-05).
* Same crash, run silently (`/VERYSILENT`) in scratch prefixes, with the WineHQ 11.0 build and with WineHQ development 11.18. So it is not caused by our build or patch.
* Likely area, unconfirmed: 32 bit Inno Setup code running through Wine's WoW64 mode, which is the only way to run 32 bit Windows code on macOS today.
* Workaround approved and added: the app unpacks Inno Setup installers with innoextract 1.9 instead of running them. Unpacking Superposition takes about 40 seconds and gives 2.7 GB. The programs are 64 bit (only the installer was 32 bit) and bundle their own Microsoft runtime DLLs.
* Scratch run of `bin/superposition.exe` with Direct3D 11: the world loaded and rendered for about 20 seconds through DXMT (`Using feature level D3D_FEATURE_LEVEL_11_0`), then stopped with `Benchmark failed (incorrect settings)` because of guessed command line options, not a graphics failure. DXMT logged `CreateGeometryShaderWithStreamOutput: not supported, expect problem` 21 times, so some effects may be missing.
* The maintainer saw the benchmark scene rendering during the scratch run, so DXMT draws Superposition's world on this Mac.
* Installed through the app (unpacked, 2026-10-13): four programs found; `Superposition.exe` chosen. Launching it closed with exit code 1 and `Failed to run launcher`. Running `bin/launcher.exe` directly in our Wine build crashed (`Unhandled page fault`) after 45 lines of `err:bcrypt:key_asymmetric_create no encryption support`.
* The same `launcher.exe` in the same prefix with the WineHQ 11.0 build started and stayed running with no such errors.
* GnuTLS 3.8.13 (with Nettle 3.10.2 and GMP 6.3.0) added to our Wine build (2026-10-13, 14 minute build): the encryption errors are gone, fixtures still pass, real install and launch tests pass. **But the launcher still crashed at the same address**, so encryption was not the cause.
* Real cause, confirmed: **DXMT**. With Wine's own `d3d11.dll`, `dxgi.dll` and `d3d10core.dll` put back in a copy of the same build, the launcher starts and stays running. The launcher's Qt interface draws through ANGLE on Direct3D 11 and asks for an interface DXMT does not provide (`D3D11Resource(tex2d): Unknown interface query 9d8e1289-d7b3-465f-8126-250e349af85d`, `IDXGIKeyedMutex`), then crashes.
* So the launcher needs Wine's own Direct3D (wined3d) and the benchmark needs DXMT (wined3d cannot reach feature level 11_0 on macOS). Our build replaces Wine's Direct3D files with DXMT's, so one game cannot use both. Next: keep both backends in the runtime and choose per program, using Wine's per program settings (roadmap item P2.2, ADR 0008).

#### Per program backends, 2026-10-13

* The starter's `Failed to run launcher` had a second cause: `NoDefaultCurrentDirectoryInExePath=1` was set in the shell that started Wine (it comes from the development tools, not from the maintainer's setup) and Wine passes it to Windows programs. With it, Wine leaves the current folder out of the program search path (`RtlGetExePath`), so the starter, which changes into `bin` and runs plain `launcher.exe`, cannot find it. Removing the variable fixes it. The app must not pass such host variables to games.
* Manual test of both backends in one prefix, with a test copy of our build (Wine's own `d3d11`, `dxgi`, `d3d10core` restored as builtin; DXMT's copies with the `Wine builtin DLL` marker at offset 0x40 cleared, so Wine treats them as native):
  * DXMT's DLLs copied into the prefix's `system32` and `syswow64`.
  * `HKCU\Software\Wine\DllOverrides`: `d3d11`, `dxgi`, `d3d10core` = `builtin` (Wine's own Direct3D by default).
  * `HKCU\Software\Wine\AppDefaults\superposition.exe\DllOverrides`: the same three = `native` (DXMT for the benchmark only).
* Result, seen by the maintainer: the launcher opened (wined3d); after choosing DirectX and Run, both screens went black for a second or two (switching to full screen), then the benchmark ran on the second monitor through several scenes at **about 160 to 170 FPS average, over 200 at times, smooth with no lag**.
* Next: build this into the runtime, profiles and app (DXMT stored beside Wine's own Direct3D; the app writes the overrides before each launch).

#### Through the app, 2026-10-13

* Installed earlier through the app (unpacked by innoextract), launched from the app with the Graphics settings in Game Details: default DXMT, `launcher.exe` set to Wine's own (wined3d). The app wrote the `DllOverrides` and `AppDefaults` settings itself before launching.
* Without the `launcher.exe` setting (first two launches) the launcher crashed with the known DXMT page fault and Wine showed its crash dialog; the app reported "Closed" because the starter program exits normally even when the launcher it started crashes.
* With the setting, the launcher opened, and the maintainer ran the benchmark at **1080p Medium, DirectX: about 60 to 65 FPS**, smooth.
* App improvements found: switch off Wine's crash dialog in prefixes, and notice crashes in programs a game's starter launches.

### A Game About Literally Doing Your Taxes, 2026-10-13

* Unity 2018.2.8f1, 32 bit (`PE32`, `UnityCrashHandler32.exe`), Mono scripting, free from itch.io, already unpacked.
* First attempt was accidentally run through the installer flow; the game started, got Direct3D 11 from DXMT (feature level 11_1) and crashed with `err:virtual:virtual_setup_exception nested exception on signal stack … addr 0x7ff8…` right after starting its audio thread.
* Scratch runs:
  * Our build with DXMT: same crash.
  * Our build with Wine's own Direct3D: crashed inside `wined3d` (Unity crash report).
  * WineHQ 11.0: crashed.
  * Our build with DXMT and the Core Audio driver disabled (`winecoreaudio.drv=d`): no crash, Unity created its Direct3D 11.1 device on the Apple M5 and fell back to no sound, then **hung** at `Begin MonoManager ReloadAssembly` with `err:virtual:virtual_setup_exception stack overflow` in two threads. No window appeared.
* Conclusion: the same class of failure as the Superposition installer. **32 bit Windows programs that depend on Windows exception and stack handling (Unity's Mono, Inno Setup) crash or hang under Wine's WoW64 mode on macOS**, in our build and in WineHQ's. This is a Wine limitation, not an app or build problem. CodeWeavers says CrossOver runs almost all 32 bit software this way, so fixes exist outside upstream Wine; finding or upstreaming them is a larger task.
* Practical rule for Phase 2 testing: choose **64 bit** games (for Unity games, `UnityCrashHandler64.exe` beside the game shows it).
* App improvements found: warn when a chosen program is 32 bit; switch off Wine's crash dialog (`winedbg`) in prefixes, since the app reports crashes itself; and the installer flow should notice when the chosen file is a game rather than an installer (for example a Unity `_Data` folder beside it).

### people watching v0.7, 2026-10-13

* Source: https://octopi-with-hats.itch.io/people-watching, free ("name your own price"). 64 bit (`PeopleWatching.exe` PE32+ x86-64, `UnityCrashHandler64.exe`), recent Unity (ships `D3D12` and DirectStorage files), Mono.
* Run twice by accident through the installer flow (so no library entry and no `launch.json`; the installer flow removed the prefix afterwards). Both times the game **opened and rendered** with DXMT at feature level 11_1, the maintainer saw it.
* **Mouse input is ignored**: options cannot be selected. Wine logs `NtUserEnableMouseInPointer enable 1 stub!`, `NtUserIsMouseInPointerEnabled stub!` and `GetPointerDevices partial stub`. Wine 11.0 already returns failure from `EnableMouseInPointer` (`dlls/win32u/input.c`), so the old "stub claims success" bug (Wine bug 53847) does not apply. A Wine 11.2 report with the same symptom in another Unity game (Wine bug 59388) found that a patch converting mouse messages into `WM_POINTER` messages made menus work. Likely cause, unconfirmed: newer Unity input reads `WM_POINTER` messages, which Wine's Mac driver never sends.
* The maintainer noted the mouse moved and worked normally in Unigine Superposition in the same Wine build, so ordinary mouse messages work; the problem is specific to games that read pointer input, which supports the `WM_POINTER` explanation.
* Next: check whether the keyboard works and whether menu items highlight on hover; then evaluate the `WM_POINTER` patch as patch 0002 for our build.
* **Fixed, 2026-10-13: patch 0002.** Added the patch from Wine bug 53847, attachment 80323 (a trimmed version of Rémi Bernon's mouse pointer emulation, posted for Wine 11.1 as fixing "the mouse in many recent Unity games"). After `EnableMouseInPointer(TRUE)`, Wine sends `WM_POINTERUPDATE`, `WM_POINTERDOWN`, `WM_POINTERUP` and wheel messages alongside the normal mouse messages and answers `GetPointerInfo`. The structure it extends was measured at 168 bytes against a 496 byte limit. With it, the game queried `GetPointerType` 70 times in 20 seconds (it now receives pointer messages) and the maintainer **played the game**: graphics, mouse and sound worked and it was "pretty smooth", with no glitches seen. Keyboard was not tried. Fixtures and the real install and launch tests still pass with the patched build.
* Status by `docs/TESTING.md` section 2.2: **partially working**, recorded in `test-records/people-watching/2026-10-13.json` (keyboard, relaunch and display mode checks not done, so not verified).
* App improvement found again: the installer flow must recognise an already installed game. This is the second time a game was run as an installer by mistake. **Done 2026-10-13**: Add Game switches to Already installed for Unity, Godot and Unreal games and warns about 32 bit programs.

### Chromium based programs, 2026-10-14

A technical note, not a game result.

* Chromium (used by NW.js, Electron and CEF programs) draws in a separate GPU process and hands the picture to the main window. Neither DXMT (`CreateSwapChain: cross-process swapchain not supported yet`) nor Wine's Mac driver with wined3d (`macdrv_surface_create DC for window … of other process: not implemented`) supports that, so such windows show only their title bar.
* The Chromium switch `--in-process-gpu` keeps GPU work in the main process and the picture appears, with DXMT and with wined3d.
* **Relevance to Steam (Phase 3):** Steam's sign in window is CEF and also shows black, so `--in-process-gpu` (or an equivalent Steam option) is the first thing to try there.

### Unigine Valley 1.0, 2026-10-14

* Free from Unigine; 32 bit (`Valley.exe` PE32), Inno Setup installer unpacked by the app. Added through the app and matched to the `unigine-valley` catalogue profile.
* The maintainer saw 2 to 3 FPS, then 1 FPS, at 1280 x 720 medium.
* Measured with the Metal HUD log (`MTL_HUD_ENABLED=1 MTL_HUD_LOG_ENABLED=1`): during loading about 75 FPS; after the world loaded, frames took 2 to 3 seconds each while the GPU time per frame was only 10 to 20 ms. The process kept about three cores busy inside Rosetta. So the bottleneck is the game's own 32 bit code, not DXMT or the GPU.
* Isolated by elimination, 45 second runs each: low quality, still stuck; without the GPUMonitor plugin, still stuck; XAudio2 instead of OpenAL (Valley's own `xaudio2_7.dll`), still stuck; Wine's built in XAudio2 (`xaudio2_7,x3daudio1_7=b`), still stuck; **sound off (`-sound_app null`): 30 to 50 FPS after warming up**.
* Likely cause, unconfirmed: Valley plays many sounds (142 sound properties) and its engine decodes them with 32 bit code that Rosetta runs very slowly. Heaven uses the same engine and library with far fewer sounds and runs normally.
* Result: the catalogue profile (version 2) starts Valley without sound and records it as a major known issue.
* Through the app with sound off (profile version 2): five launches, free flight for 8.5 and 7 minutes, a timed run of 2 minutes 11 seconds ended early by the maintainer. The maintainer saw just under 40 FPS on average with drops, at times to about 1 FPS. F9 did not start the benchmark in four launches. Recorded as partially working.

### Supermarket Together, 2026-10-15 (first Steam game)

* Free on Steam (app 2709570), installed by the maintainer through Steam in Susi (P3.3). Unity 2023.2, 64 bit, Direct3D 11 (a `D3D12` folder is also shipped), about 11 GB. Co-op, playable alone. Whether it uses anti cheat was not checked; nothing in its folder or logs suggests it.
* With Wine's own Direct3D (then the Steam prefix's default) Unity failed: `d3d11: failed to create device and context (80004005)`, then "Failed to initialize graphics".
* With DXMT the game started, and its log shows `Direct3D 11.0 [level 11.1]` on the Apple M5. The maintainer reported "the game worked". First with a hand typed per program override (`Supermarket Together.exe`), then, after ADR 0012, with no game setting at all.
* Through Susi's library (P3.5), automated: found from Steam's manifest, started by Steam with `-applaunch`, followed as running, stopped by Susi, about 25 to 30 seconds per run (`RealSteamTests`, `RealSteamGameTests`).
* Through the new build, by the maintainer, 2026-10-15: Susi found the game by itself; Steam (now DXMT by default, its own programs on wined3d) showed a black window for a second, closed, reopened, was black in the middle until its data loaded, then looked fine, which is Steam's normal start up. Play in Susi's Library started the game quickly (Direct3D 11 on DXMT in its log); the maintainer closed it soon after.
* Not yet recorded as a test: a 15 minute play session with a save, relaunch and load, and checks of smoothness, sound, keyboard and mouse still need the maintainer (`docs/TESTING.md` section 2.1).
* Seen along the way: Steam shows a "Steam Service Error" asking to install its Windows service with administrator rights. Cancel is safe; games install and run without it. The service only matters for some anti cheat systems, which Susi does not support (P3.6).

### Freedoom with GZDoom, 2026-10-15 (first Vulkan game, G2)

* Free and open source: GZDoom 4.14.2 for Windows (GPL, official ZDoom release on GitHub; `gzdoom.exe` SHA 256 `ec706c2e…`, no checksum published by the project) and Freedoom 0.13.0 (BSD style licence; zip matched the project's signed `CHECKSUM` file). Freedoom is a free replacement for Doom's levels, monsters and sounds. Unpacked to `~/Games/Freedoom (GZDoom)` on the maintainer's Mac.
* Run directly with the new runtime `wine-11.0-vulkan` and `-iwad freedoom2.wad +vid_preferbackend 1` for 40 seconds: GZDoom's log shows `Vulkan device: Apple M5`, Vulkan 1.2 through MoltenVK, OpenAL sound opened, MAP01 loaded and the demo playing ("Picked up some bullets"). No Vulkan errors in Wine's output.
* Not yet seen by a player; not recorded as a test.

### Direct3D 12, 2026-10-15 (G3 groundwork)

A technical note with the new `d3d12-clear` test program.

* **Wine's own Direct3D 12 (vkd3d) on MoltenVK works for the basics:** on `wine-11.0-vulkan`, `d3d12-clear` created a device, swap chain, command lists and fences and presented 770 frames in 10 seconds. Wine reports its placeholder adapter name ("NVIDIA GeForce 6800"). Real Direct3D 12 games need much more than a clear, so this proves the path, not the games.
* **Apple's D3DMetal does not work with our Wine yet.** (Diagnosed partly by reading D3DMetal's machine code, which Apple's licence forbids; not to be repeated.) The maintainer downloaded the Game Porting Toolkit's evaluation environment 4.0 beta 3 from Apple (`redist/lib`: `D3DMetal.framework`, signed by Apple, `libd3dshared.dylib`, and Wine side `d3d12`, `dxgi`, `d3d11`, `d3d10`, `nvapi64`, `nvngx` libraries). Copied into a throwaway copy of the runtime, `d3d12-clear` crashed in D3DMetal's `d3d12.so`: `WineMonitor::Init` called its stored address of `NtUserEnumDisplayMonitors` before D3DMetal had looked it up (`ResolveWin32Symbols`, `dlsym(RTLD_DEFAULT, …)`, run from `PatchWin32DispatchFunctions`). Our Wine exports every name D3DMetal looks up (`macdrv_functions`, `ntdll_get_unix_file_name`, `ntdll_get_dos_file_name`, the `NtUser…` display functions), so the difference is in how Apple's Wine starts these libraries. Apple's readme says the libraries "must be configured with a custom version of the Wine translation environment"; CrossOver and Gcenx's `wine-crossover` builds provide that.
* Licence: Apple's Game Porting Toolkit licence allows installing and using it on Apple hardware to develop, test or evaluate games, and non-commercial distribution. Susi still treats it as user installed only (ADR 0003, `THIRD_PARTY.md`).

### D3DMetal with a CrossOver based Wine, 2026-10-15 (G3)

* Built `~/Wine/wine-cx26.3-vulkan` from CodeWeavers' published CrossOver 26.3.0 source (Wine 11.0, LGPL; SHA 256 pinned in `build-wine.sh`) with MoltenVK, patch 0003 and DXMT. CrossOver's Wine already has what patches 0001 (Mac window functions, here CrossOver's own `macdrv_functions` for D3DMetal) and 0002 (pointer messages) add, so they are skipped.
* **Correction, same day: D3DMetal did not actually run.** `d3d12-clear` passed with `WINEDLLPATH` pointing at the toolkit, but a check of the libraries in the running process showed MoltenVK and no `D3DMetal.framework`: Wine searches its own library folder before `WINEDLLPATH`, so its own `d3d12.dll` (vkd3d) always won. The adapter name ("Apple M5" or "NVIDIA GeForce 8800 GTX") comes from Wine's `dxgi`, not from D3DMetal, so it is no evidence. With Apple's libraries placed ahead of Wine's own in a throwaway copy of the runtime, D3DMetal did load and then crashed on an empty function pointer, as it did with standard Wine; so CrossOver's Wine alone is not enough, and the difference lies in how CrossOver's app starts it. Next: study the open source D3DMetal setups (Gcenx `wine-crossover`, `game-porting-toolkit`). Apple's licence forbids disassembling the toolkit, so diagnosis must not look inside Apple's binaries.
* **Steam's window conflicts with the full D3DMetal set** (these libraries were visible to Steam, so they matter even though D3DMetal never drew). With all of Apple's libraries visible, `steamwebhelper.exe` crashes in a loop: Apple's `nvapi64` causes a stack overflow, and Apple's `d3d11`/`dxgi` and the `CX_APPLEGPTK_LIBD3DSHARED_PATH` setting together make Chromium stop itself. With only Apple's `d3d12` and `d3d12core` and no `CX_APPLEGPTK_LIBD3DSHARED_PATH`, Steam's web helper started once and stayed up.
* In CrossOver's Wine, Wine's own Direct3D uses its Vulkan renderer by default, which failed to compile Steam's shaders (black Steam window); `WINE_D3D_CONFIG=renderer=gl` brings back the OpenGL renderer standard Wine uses.
* Repeated manual restarts left orphaned Wine processes whose server had been ended (several Steam icons in the Dock, glitched windows); the maintainer asked to close everything. Lesson: experiments with the maintainer's own Steam must go through one controlled start and stop, not repeated restarts.
* The Wukong benchmark itself has not been tried on D3DMetal yet. It needs Wine Mono (`.NET`), now installed in Steam's environment (component `winemono`).

### D3DMetal versions and Wine versions, 2026-10-15 (G3)

What works, tested with `d3d12-clear` only, all in throwaway environments (Steam untouched):

| Wine | D3DMetal | Result |
|---|---|---|
| Apple's toolkit Wine 7.7, Gcenx release `game-porting-toolkit-3.0-3` (SHA 256 matches his Homebrew cask) | 3.0 (bundled in that release) | **Works**: adapter "AMD Compatibility Mode", which only D3DMetal reports; 760 frames |
| Same | 4.0 beta 3 (the maintainer's download) | `d3d12.dll` failed to initialize (`c0000142`) |
| CrossOver 26.3 source (Wine 11.0), our build | 4.0 beta 3, ahead of Wine's own libraries | Crash on an empty function pointer at start |

How the open source setups do it (read from their public sources, not from Apple's binaries):

* Gcenx's MacPorts recipe for the toolkit Wine adds one patch, `1002-ntdll-d3dmetal-env.diff`: a `WINEDLLPATH_PREPEND` setting whose folders come before Wine's own, and links Wine with an rpath to D3DMetal's `external` folder. His launcher sets `WINEDLLPATH_PREPEND` to the D3DMetal folder, plus `WINEESYNC=1` and `MTL_HUD_ENABLED=1`.
* In D3DMetal 3.0 and 4.0 beta 3 the Wine side `.so` files are links to `../../external/libd3dshared.dylib`.
* Whisky (archived, GPL) used the toolkit Wine with D3DMetal inside the Wine folder and only set ordinary settings (`WINEESYNC`, `MTL_HUD_ENABLED`, `D3DM_SUPPORT_DXR`, `ROSETTA_ADVERTISE_AVX`).
* Apple's readme says to replace `lib/wine` with D3DMetal's; for the toolkit Wine package that would delete Wine's own 686 libraries, so the files have to be laid over it instead.

Conclusion so far: a working D3DMetal path exists with the toolkit Wine 7.7 and D3DMetal 3.0. Whether Steam (and our patch 0003) works on Wine 7.7 is untested.

Later the same evening:

* **D3DMetal 3.0 works with our CrossOver 26.3 source Wine 11** when its libraries come before Wine's own (throwaway copy of the runtime with D3DMetal's `d3d10`, `d3d11`, `d3d12`, `dxgi` in the Wine library folder, `.so` files as links to `external/libd3dshared.dylib`): `d3d12-clear` reported "AMD Compatibility Mode", about 750 frames. It needs D3DMetal's own `dxgi` (with `dxgi` disabled it does not start); `CX_APPLEGPTK_LIBD3DSHARED_PATH` is not needed.
* **Steam works with it:** a fresh throwaway Steam on that runtime (`WINE_D3D_CONFIG=renderer=gl`) updated, its web helper started once with no crashes, and the maintainer saw its window. The crash loop seen earlier belonged to D3DMetal 4.0 beta 3.
* **Steam on Apple's toolkit Wine 7.7 does not work:** after updating it ran without ever showing a window or a Dock icon.
* Plan: a patch like Gcenx's `WINEDLLPATH_PREPEND` for our CrossOver source build, so Susi can put the user's own D3DMetal 3.0 ahead of Wine's libraries without changing the runtime; the maintainer downloads Game Porting Toolkit 3.0 from Apple.

### Black Myth: Wukong Benchmark Tool, 2026-10-16 (first Direct3D 12 game on D3DMetal)

* Free on Steam (app 3132990), Unreal Engine 5, Direct3D 12, needs .NET (Wine Mono). Through Susi only: D3DMetal 3.0 imported in Settings from the maintainer's "Evaluation environment for Windows games 3.0" download; Steam entry on `wine-cx26.3-vulkan`; per program graphics `b1-Win64-Shipping.exe` → D3DMetal (DirectX 12).
* **Steam's own programs must not use D3DMetal:** with D3DMetal ahead of Wine's own libraries, Steam's web helper hung in its compositor thread (`DCompositionCreateDevice3`, then `loader_section` wait timed out) and Steam showed only its loading spinner. With `steam.exe` and `steamwebhelper.exe` on DXMT, Steam's library loaded.
* Steam had registered itself to start with Windows (`-silent`); Wine started it during Susi's environment update without Susi's settings (black window), and Susi waited for it forever. Ended by asking that Steam to quit.
* **The benchmark started on D3DMetal:** Unreal Engine showed its "known issues with the AMD graphics driver" box naming "AMD Compatibility Mode", which is D3DMetal's adapter; after "No" a dark scene with a small lit shape appeared, and D3DMetal's shader cache for the benchmark grew to 15 MB. The maintainer stopped it after a few minutes without further progress on screen. Whether it was still translating shaders on first run is not known yet.
* After quitting Steam from the Dock, a leftover web helper kept Susi's output pipes open and Susi stayed at "Stopping…" until Steam's Wine processes were ended.
* Later runs, 01:00 to 01:30: the benchmark window stopped responding (macOS spinning cursor) every time, in borderless full screen on the maintainer's portrait monitor (the game had picked 1080 x 1920) and in a 1280 x 720 window (set in its `GameUserSettings.ini`, original kept as `.susi-backup`). While frozen it used about 3% CPU and D3DMetal's shader cache stayed at 15 MB, so it was waiting, not working. Unreal's crash reports were written at the moments it was stopped (null access) and do not explain the freeze.
* Pressing Play in Steam's own window does not use Susi's launch options; only Play in Susi passes them (`-applaunch … <options>`).
* Leads for the next session: `WINEESYNC=1` or `WINEMSYNC=1` (Gcenx's and Whisky's D3DMetal setups set them), other D3DMetal settings from Apple's readme, and capturing the game's own Wine output.

### Black Myth: Wukong Benchmark Tool runs, 2026-10-16

* **The full benchmark ran on DXMT:** 60 FPS average, 85 maximum, 49 low 5%, 10 minimum, 900 x 1600 windowed, Low preset, FSR (super resolution 45), frame generation on, "DX12 Off"; the benchmark named the graphics card "Apple M5". The maintainer: smooth, nothing felt wrong; graphics decent, not the full look at Low. Record `test-records/black-myth-wukong-benchmark/2026-10-16.json`, partially working.
* How it got there: `WINEMSYNC=1` and Rosetta code registration (`CX_APPLEGPTK_LIBD3DSHARED_PATH`) did not stop the freeze on D3DMetal. While frozen, one thread repeated Wine's "calling personality routine in system library not supported yet" thousands of times and Rosetta reported "unexpectedly need to EmulateForward on a synchronous exception". The game's saved settings said `"Dx12", "0"`, so it draws with Direct3D 11, and its loaded libraries showed D3DMetal's `d3d11`, `d3d12` and `dxgi`.
* On DXMT alone it crashed at start (`EXCEPTION_ACCESS_VIOLATION 0x0020019008070c10`, the same address as when D3DMetal's `d3d12` met another `dxgi`): the engine probes Direct3D 12 even in Direct3D 11 mode, and found D3DMetal's. With `d3d12` and `d3d12core` switched off for the program, it fell back to Direct3D 11 on DXMT and ran. Susi now switches Direct3D 12 off for every program set to DXMT.

### Black Myth: Wukong Benchmark Tool on D3DMetal with Direct3D 12, 2026-10-16 (G3)

* **The full benchmark ran with Direct3D 12 on D3DMetal:** 80 FPS average, 111 maximum, 62 low 5%, 1 minimum, 900 x 1600 windowed, Low preset, FSR (super resolution 45), frame generation **off**; the results screen said "DX12 On" and named the graphics card "AMD Compatibility Mode" (D3DMetal). The game's process had D3DMetal's `d3d12` and `d3d11` and `D3DMetal.framework` loaded and no DXMT (checked with `vmmap`). Same settings as Susi uses: `wine-cx26.3-vulkan`, D3DMetal 3.0 first only for this launch, Steam's programs on DXMT, `b1-Win64-Shipping.exe` on D3DMetal, launch option `-dx12` (the game's own setting said `"Dx12", "0"`).
* **Why it froze before:** with frame generation on (`"InsertFrame", "1"` in `GameUserSettings.ini`), one thread wrote to address 0 inside `D3DMetal.framework` (seen with `WINEDEBUG=+seh` and the address looked up in `vmmap`; Apple's code was not inspected). Wine's exception dispatch then failed in `ntdll` 3,182 times in a row (the "calling personality routine in system library not supported yet" lines: unwinding through D3DMetal's Mac side frames), which is the freeze with almost no processor use. Every D3DMetal run printed that line tens of thousands of times; the working DXMT run printed it 7 times.
* **What fixed it:** frame generation off (`"InsertFrame", "0"`) and the upscaler setting `"Dlss", "0"`; the results screen still showed FSR super resolution. Run 4 had no access violations and used one to two cores throughout. Whether `"Dlss"` matters was not tested separately. The earlier freeze "on DXMT's Direct3D 11 settings" was the same fault, because the game used D3DMetal's `d3d11` then.
* CrossOver's D3DMetal support is in our build and working: `libd3dshared.dylib` loads through `CX_APPLEGPTK_LIBD3DSHARED_PATH` and every native module, including the 870 MB game program, is registered as a non native code region (`WINEDEBUG=+module`).
* The game's settings before these tests are kept as `GameUserSettings.ini.susi-before-dx12-tests`; the working settings stay in place (they also suit DXMT).
* Not yet a test record: the profile stays on DXMT, which works without the user's own D3DMetal.

### Rockstar Games Launcher, 2026-10-17 (G4)

* Rockstar's official installer (`gamedownloads.rockstargames.com`, 111 MB, Rockstar's own installer carrying two WiX bundles of Microsoft Visual C++) installs silently with `/quiet /norestart`. On `wine-cx26.3-vulkan` it finished in about a minute; on `wine-11.0-dxmt-exports` it installed everything, then kept one core busy at "Preparing to Install" and never exited, with or without its window. Susi's Set Up Rockstar Games Launcher therefore installs on the CrossOver based runtime.
* The launcher needs Social Club (`C:\Program Files\Rockstar Games\Social Club`). It downloads `Social-Club-Setup.exe` 2.4.0.240 itself and installs it silently on its first start, restarting itself as `Launcher.exe -upgrade` (Susi now follows such hand overs).
* Its programs crash on DXMT (`SwapDeviceContextState`, a Direct3D 11.1 call DXMT lacks); with Wine's own graphics (OpenGL renderer on the CrossOver based runtime) the Social Club window starts.
* Wine links the prefix's `Documents` to the Mac's `~/Documents`, so the launcher wrote `~/Documents/Rockstar Games`. Once a macOS privacy prompt about Documents was pending, the launcher froze at "Connecting to Rockstar Games Services" (and so did reading that folder from Terminal) until the maintainer answered it.
* The sign in window (700 x 800, owned by `SocialClubHelper.exe`) opened on the portrait monitor behind other windows; `CGWindowListCopyWindowInfo` showed it on screen there. Signing in is not tried yet; a CodeWeavers forum user reports error 1.000.7 at sign in on CrossOver 26.2.
* The maintainer bought Red Dead Redemption 2 on Steam (app 1174180); not downloaded yet. Its profile gives `Launcher.exe`, `SocialClubHelper.exe` and `RockstarErrorHandler.exe` Wine's own graphics in Steam's entry.
* 2026-10-18, through Susi (star button, then Play): installs on the CrossOver based runtime, Social Club installs, and with private folders there was no Documents prompt. Social Club's own log (`Documents\Rockstar Games\Social Club\socialclub_launcher.log`, UTF-16) reaches `PAGE_READY` and `START_SIGN_IN` for `https://rgl.rockstargames.com/launcher`, so the sign in page loads. A Wine window trace (`+macdrv,+win`) shows "Rockstar Games - Sign In" (700 x 800, owned by `SocialClubHelper.exe`, with a `CefBrowserWindow` child) created, shown (`show_window` cmd 5), made the foreground window and never hidden; macOS lists it on screen. The maintainer sees nothing there, not even a frame. Social Club runs Chromium with off screen rendering, SwiftShader and GPU compositing off, and presents through OpenGL.
* Tried without success: Wine's own graphics for every program; Social Club's browser on DXMT (no crash, still invisible); a Wine virtual desktop (`HKCU\Software\Wine\Explorer` Desktop; this CrossOver based Wine still made separate Mac windows); adding `--in-process-gpu` to `SocialClubHelper.exe` like patch 0003 does for Steam (the browser then crashed while loading the page, "Main browser connection lost", so the patch change was reverted). The launcher's process list must be matched by its Mac path too: Susi starts `Launcher.exe` with a Mac path.
* Next: compare with CrossOver's free trial, where a CodeWeavers forum user saw this sign in page.
* 2026-10-18, ready for RDR 2's Vulkan mode: on `wine-cx26.3-vulkan` (Steam's runtime) the fixture run (`make spike-wine`) passed `vulkan-clear` ("device: Apple M5, frames: 754", MoltenVK), `d3d11-triangle`, `gui-window`, `audio-tone`, `controller-input` and `window-modes`; `d3d12-clear` failed with exit code 13 only because the runner gives every program DXMT, which Susi never does for Direct3D 12.

### Red Dead Redemption 2 and the Rockstar sign in, CrossOver comparison, 2026-10-20 (G4)

* Downloaded through Susi's Steam (119 GB, 123 files). Steam's first run installed the Rockstar Games Launcher and Social Club in Steam's prefix. Played from Susi with Rockstar's programs on Wine's own: the launcher updated itself, reached "Connecting", and Social Club loaded the sign in page (`PAGE_READY`) but its window stayed invisible, as with the standalone launcher.
* The maintainer then installed CrossOver 26.3 (trial) and Steam in a bottle. The game was copied from Susi's Steam with APFS clones (`cp -c`, no extra disk space; all 123 file sizes checked) plus `appmanifest_1174180.acf`; CrossOver's Steam accepted it without downloading. **In CrossOver the sign in window appeared.**
* Differences seen from outside (process flags and loaded libraries only):
  * CrossOver: Social Club's browser runs with `--in-process-gpu` (no separate GPU process), `--use-angle=swiftshader`, off screen rendering, and has `D3DMetal.framework` and `dxgi.dll` loaded. `Launcher.exe` uses Wine's own `d3d11` and `wined3d` with Vulkan (MoltenVK).
  * Susi: Social Club's browser runs with a separate `--type=gpu-process` and `--disable-gpu-compositing`, presenting through OpenGL.
  * CrossOver's bottle has no Social Club specific registry or environment settings (`cxbottle.conf`: only `WINEMSYNC=1`), and the CrossOver Wine source has no `--in-process-gpu` code. So Social Club chooses its own flags from the graphics it detects: with D3DMetal it keeps GPU work in process.
* Next experiment for Susi: Social Club on D3DMetal with the launcher on Wine's own. Susi currently turns Wine's own into DXMT in a D3DMetal launch (ADR 0014), and the launcher crashes on DXMT, so that rule needs an exception for this test.
* The maintainer played about 2 to 3 hours in CrossOver. RDR 2's own settings (`Documents\Rockstar Games\Red Dead Redemption 2\Settings\system.xml`, in the Mac's Documents because CrossOver links it) say `kSettingAPI_DX12`, windowed 600 x 800: it ran with Direct3D 12 through D3DMetal, and showed AMD's driver version warning (D3DMetal presents itself as an AMD card). So the combination for Susi to try is: launcher on Wine's own, Social Club on D3DMetal, `RDR2.exe` on D3DMetal with Direct3D 12.
* 2026-10-20 night, Susi's standalone Rockstar environment with every program on D3DMetal: "The Rockstar Games Launcher failed to initialize". So the launcher must stay on Wine's own while only Social Club gets D3DMetal, as in CrossOver. Susi's D3DMetal is one setting per launch (`WINEDLLPATH_PREPEND` inherited by every program), so this needs D3DMetal per program: next work item.
* 2026-10-25, D3DMetal per program (ADR 0020), on a clone of `wine-cx26.3-vulkan` with the rebuilt `ntdll.so`, Susi's Rockstar environment, launcher on Wine's own and only `SocialClubHelper.exe` on D3DMetal: Social Club's graphics process loaded `D3DMetal.framework`, the launcher kept `wined3d`, but Social Club still started a separate GPU process with `--disable-gpu-compositing` (CrossOver: `--in-process-gpu`) and its window stayed invisible. With the launcher on Wine's Vulkan renderer (as in CrossOver, without `WINE_D3D_CONFIG=renderer=gl`) the launcher stopped at start ("Initializing group 1"), as it did on the first day.
* Why Wine's Vulkan renderer fails for the launcher in Susi: Wine reports "None of the requested D3D feature levels is supported on this GPU with the current shader backend". CrossOver's MoltenVK is CodeWeavers' fork of 1.2.10 (in `sources/moltenvk` of the published CrossOver source), whose `MVKDevice.mm` sets `_features.geometryShader = true` ("Required by DXVK for D3D10"); Khronos' MoltenVK 1.4.2, which Susi's runtimes use, reports no geometry shaders, so wined3d's Vulkan renderer offers no Direct3D 10 or 11 feature level. Next: build CodeWeavers' MoltenVK into a runtime clone and run the launcher on Wine's Vulkan renderer (needs the maintainer's yes: it changes a component).
* 2026-10-25, CodeWeavers' MoltenVK 1.2.10 built from the CrossOver source (its own SPIRV-Cross kept) and put into the runtime clone: the launcher now runs on Wine's Vulkan renderer like in CrossOver (winevulkan and MoltenVK loaded, no feature level error), Social Club's graphics process gets D3DMetal, a 700 x 800 window is on screen by macOS's list, but the maintainer still saw nothing, and Social Club still chose a separate GPU process with `--disable-gpu-compositing`. Its logs do not say why. `--in-process-gpu` appears nowhere in CrossOver's Wine libraries or app files (plain or UTF-16), so Social Club picks it itself.
* The maintainer reports that CrossOver sometimes shows the same invisible Steam or launcher window, fixed there by quitting and reopening: part of this may be timing in how Wine's Mac driver shows a new window.

### Red Dead Redemption 2 runs in Susi, 2026-10-25 (G4)

* **RDR 2 started and plays in Susi** (through Susi's Steam, maintainer watching): new game from the beginning, the game window titled "Red Dead Redemption 2", `RDR2.exe` in Susi's Steam prefix with `D3DMetal.framework` loaded. CrossOver was not involved.
* Setup, all on the runtime clone `wine-cx26.3-vulkan-perprogram` (CrossOver 26.3 source Wine with the per program patch 0004 `ntdll.so`, a `kernelbase.dll` whose patch 0003 also adds `--in-process-gpu` to `SocialClubHelper.exe`, and CodeWeavers' MoltenVK 1.2.10 built from the CrossOver source):
  * Steam's programs on DXMT; `Launcher.exe`, `PlayRDR2.exe` and `RockstarErrorHandler.exe` on Wine's own with the Vulkan renderer (no `WINE_D3D_CONFIG=renderer=gl`); `SocialClubHelper.exe` and `RDR2.exe` on D3DMetal through `WINEDLLPATH_PREPEND_PROGRAMS`.
  * RDR 2's `system.xml` set to `kSettingAPI_DX12` (copied from the CrossOver copy's settings into Susi's private Documents; without it the game used its default and stopped with `ERR_GFX_STATE`).
* Order of findings that day: the standalone launcher and the Steam route without `--in-process-gpu` kept the sign in window invisible (three tries, so not timing); with it, Social Club's window appeared (already signed in, offering cloud saves, declined to keep the maintainer's CrossOver progress separate).
* Next: make these permanent (rebuild the runtime with patches 0003 and 0004 and CodeWeavers' MoltenVK, per program renderer choice instead of the global `renderer=gl`, RDR 2's profile), then a test record.

### Runtime `wine-cx26.3-r2`, 2026-10-25 (ADR 0021)

* Built by `build-wine.sh … crossover` (patches 0003 with `SocialClubHelper.exe`, 0004 per program, CodeWeavers' MoltenVK 1.2.10 built from the CrossOver source) plus `install-dxmt.sh`. Same files as `wine-cx26.3-vulkan` plus the licence notices and the `vulkan-renderer` and `d3dmetal-per-program` markers.
* `make spike-wine` (`Spikes/runtime-evaluation/output/20261025-202056-cx26.3-r2`): same results as `wine-cx26.3-vulkan` on 2026-10-18; `d3d11-triangle` now runs on Wine's Vulkan renderer (no `renderer=gl`) and exits 0; `d3d12-clear` fails without D3DMetal, as before.
* `make real-tests` with `LIBRARYFEATURE_CROSSOVER_WINE` set to it: all passed (Steam test skipped). Its 85 MB archive installs and runs a game (`RealRuntimeInstallTests`). `Runtimes/runtimes.json` now lists it.
* The maintainer's Susi library was switched to it (Steam and the Rockstar launcher), with Steam's `SocialClubHelper.exe` and `RDR2.exe` on D3DMetal. Next: RDR 2 started from Susi itself, not the test helper.
* **Started from Susi itself, 2026-10-25:** the first Play from the rebuilt app reached the game, which stopped with Rockstar's "game error, reboot and restart": Steam's entry for RDR 2 is `PlayRDR2.exe` (Wine's own), so Susi started Steam's session without D3DMetal and replaced every D3DMetal choice with DXMT. Fixed (on runtimes marked `d3dmetal-per-program`, Steam's session keeps D3DMetal whenever any of its programs uses it). The next Play worked end to end: Steam, Rockstar's connecting window, the launcher, then the game, `RDR2.exe` on `wine-cx26.3-r2` with D3DMetal's `libd3dshared.dylib` loaded and the prefix's D3DMetal list `RDR2.exe`, `SocialClubHelper.exe`, `b1-Win64-Shipping.exe`. Maintainer: "worked this time correctly from susi itself". Earlier the same day, on the test runtime, they found it smooth.
