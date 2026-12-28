# RuntimeKit

Finds Wine installations, checks they work and builds the commands that run Windows programs (roadmap item P1.6; FR-RT-01 to FR-RT-04; ADR 0005). Depends only on `CoreModels`.

## Types

| Type | Purpose |
|---|---|
| `ProcessRunner` | The one way the app starts programs: an executable URL and an argument array, with a timeout. Never a shell (`CLAUDE.md` golden rule 5) |
| `FoundationProcessRunner` | The real runner, built on `Process` |
| `ProcessCommand`, `ProcessResult` | A fully resolved command and its outcome |
| `CompatibilityRuntime` | Protocol for a runtime the app can drive (FR-RT-01) |
| `WineRuntime` | The Wine adapter: health check, launch commands, prefix initialisation |
| `WindowsProgram` | A Windows executable plus its arguments, environment and working directory |
| `RuntimeHealth`, `RuntimeInfo` | Health check result: version and architectures, or a categorised error |
| `RuntimeArchitecture` | `intel` (`x86_64`) or `appleSilicon` (`arm64`) |
| `HostInfo` | Chip, macOS version and architecture of this Mac (FR-RT-03) |
| `WineRuntimeDetector` | Finds Wine installations in given folders |
| `RuntimeManager` | Actor holding every detected installation and its health |
| `RuntimeError` | Errors with plain English messages and suggested actions (FR-RT-04) |
| `GraphicsConfiguration` | A game's default graphics backend plus per program overrides |
| `WindowsComponent` | An allowlisted Windows component (`CoreModels.WindowsComponentID`): Microsoft's installers with pinned address, SHA 256, quiet arguments and success exit codes, and the DLLs Wine should then take from Microsoft |
| `WindowsFonts` | Links the Mac's own copies of the usual Windows fonts into a new prefix's `C:\windows\Fonts`, which Wine leaves empty; programs that read that folder themselves crash without them (Krita 5.3.5). It also lists them in the registry at every launch, as an installer would: Wine drops its own entry for a font that is in that folder, and Chromium then finds no system font and calls itself until it crashes (Steam's sign in page stayed on its spinner, 2026-12-28) |
| `VerifiedDownloader`, `ComponentSource` | Downloads an installer (or, with `file(at:sha256:)` and its own host list, any pinned file such as a runtime archive), checks its SHA 256 and keeps it in a cache folder; `ComponentSource` is the protocol LaunchKit uses, so tests need no network |
| `RuntimeRelease` | One downloadable Wine runtime: folder name, Wine version, SHA 256, size and an optional HTTPS address (only `github.com`). `catalogue(in:)` reads `runtimes.json` and drops unsafe entries (names that are not one plain folder name, bad fingerprints, non HTTPS addresses) |
| `RuntimeInstaller` | Installs a runtime archive into a folder: checks its SHA 256 first, unpacks it with `/usr/bin/tar` into a hidden staging folder (tar refuses absolute and `..` paths), requires exactly `<name>/bin/wine` and `bin/wineserver`, never replaces an installed runtime, and removes the staging folder whatever happens (ADR 0018) |
| `InstallerDownloader` | Downloads an installer over HTTPS from an allowed host into a folder and reports its SHA 256, without pinning it (used for Steam's installer, ADR 0011). Shares `HTTPSDownload` with `VerifiedDownloader` |
| `D3DMetalLibraries`, `D3DMetalImporter` | The user's own D3DMetal (Apple Game Porting Toolkit): imports it from Apple's disk image after checking Apple's signature, and describes the imported folder (ADR 0014) |
| `ProcessEnvironment` | Builds every child process's environment: the app's own, minus host settings that change Windows behaviour (`NoDefaultCurrentDirectoryInExePath`, any `WINE…`), plus the command's settings |

## Health check

`WineRuntime.healthCheck()` runs these steps in order and stops at the first problem:

1. `bin/wine` and `bin/wineserver` exist and are executable, otherwise `missingFiles`.
2. Rosetta 2 works: `/usr/bin/arch -x86_64 /usr/bin/true` must succeed, otherwise `rosettaMissing` with the install command as a suggested action.
3. The architecture is read from the first bytes of `bin/wine` (Mach-O header; thin and universal files).
4. `wine --version` must print `wine-<version>`. A process killed by a signal before printing anything is reported as `blockedByMacOS`, because that is what Gatekeeper does to unapproved builds (seen in Phase 0); the suggested action points to System Settings. The app never bypasses Gatekeeper itself (`SECURITY.md` T9).

## Commands

* **Launching:** `makeCommand(running:prefix:)` returns `wine <executable> <arguments…>` with `WINEPREFIX` set. `WINEPREFIX` always wins over the program's own environment, so nothing can point a game at another game's prefix. `WINEDLLOVERRIDES` always starts with `mscoree,mshtml=` (or only `mshtml=` once the prefix has Wine Mono), followed by the program's own overrides, so Wine never prompts to install its optional .NET (Mono) or browser (Gecko) add ons.
* **Updates:** `prefixNeedsUpdate(_:)` repeats Wine's own check from `programs/wineboot/wineboot.c`: the prefix's `.update-timestamp` must hold the modification time, in seconds, of the runtime's `share/wine/wine.inf`. A missing file or a different time means Wine would update the prefix at the next start, which happens after switching Wine builds; `disable` turns updates off. `updatePrefix(at:)` runs `wineboot --update`, with the add ons disabled, then ends every process in the prefix (`wineserver -k`): an update also starts the programs Windows would start at login (`Run` keys), such as Steam with `-silent`, and waiting for them never ended. Nothing else runs in the prefix at that point, because updates happen just before a launch.
* **Stopping:** `terminateProcesses(in:)` runs `wineserver -k` for that prefix, ending every Wine process in it, including stuck ones and anything the game started.
* **Settings files:** `configurationFileNames` lists the files in a prefix that hold its settings, for backups (PrefixKit): `system.reg`, `user.reg`, `userdef.reg`, `.update-timestamp` and `.susi-graphics-programs`. `.susi-d3dmetal` and `.susi-dlss` record what the last launch used and are rewritten by every launch.
* **New prefixes:** `initialisePrefix(at:)` runs `wine wineboot --init`, then `wineserver -w` to wait until Wine has finished, with the add ons disabled.

## D3DMetal (ADR 0014)

`D3DMetalImporter.importLibraries(from:into:)` mounts the disk image read only (`hdiutil attach -readonly -nobrowse -noautoopen`, always detached afterwards), checks `redist/lib/external/D3DMetal.framework` against the code requirement `anchor apple and identifier "com.apple.D3DMetal"` with the Security framework, and copies `D3DMetal.framework`, `libd3dshared.dylib`, the `d3d10`, `d3d11`, `d3d12` and `dxgi` libraries (the Unix side `.so` files are links to `../../external/libd3dshared.dylib` and stay links) and `License.rtf` into a staging folder, which then replaces the destination. Apple's AMD imitation is not copied. The two DLSS libraries go into their own `dlss` folder, because `nvapi64` crashed Steam's web helper; only launches with `dlssPrograms` use that folder, and only those programs may load them (ADR 0030). A failure leaves nothing behind.

`WineRuntime(installation:d3dmetal:)`: when the installation is marked `share/susi/crossover`, every command gets `WINEMSYNC=1` (CrossOver's Mach based synchronisation, on by default in CrossOver; it must be on for every process of a prefix, including `wineboot` and `regedit`, because Wine's server starts with it), `ROSETTA_ADVERTISE_AVX=1` and `DOTNET_EnableWriteXorExecute=0` (AVX for games under Rosetta and .NET 7 and 8 support, ADR 0025) and launches get `WINE_D3D_CONFIG=renderer=gl` unless the installation is also marked `share/susi/vulkan-renderer` (built with CodeWeavers' MoltenVK, ADR 0021), where Wine's own Direct3D keeps its Vulkan renderer; when the D3DMetal folder is also complete, the runtime offers the `d3dmetal` graphics backend, which sets those slots to `builtin`. Only a launch whose settings use `d3dmetal` somewhere gets `WINEDLLPATH_PREPEND` pointing at D3DMetal's `wine` folder (Wine patch 0004), so Wine's builtin `d3d10`, `d3d11`, `d3d12` and `dxgi` are D3DMetal's; `applyLaunchSettings` records this with a `.susi-d3dmetal` file in the prefix, which `makeCommand` reads. In such a launch "Wine's own" cannot be honoured (its slots would reach D3DMetal, which hung Steam's compositor), so programs set to `wined3d` get DXMT instead when the runtime has it. On a runtime marked `share/susi/d3dmetal-per-program` (ADR 0020), when only some programs are set to `d3dmetal`, the marker file lists them and `makeCommand` passes them as `WINEDLLPATH_PREPEND_PROGRAMS`: only those programs get D3DMetal, and "Wine's own" stays Wine's own for the rest. Without `d3dmetal` in the settings, "Wine's own" stays Wine's own.

A program with `programArguments` gets `WINE_PROGRAM_ARGUMENTS`, one `<program>=<option>` per line, which Wine patch 0005 adds when another program starts them (ADR 0029).

When the installation has `lib/gstreamer-1.0` (built with video playback, ADR 0026), every launch gets `GST_PLUGIN_SYSTEM_PATH` pointing there, `GST_REGISTRY` set to `gstreamer-registry.bin` inside the prefix and `GST_REGISTRY_FORK=no`, so Wine's `winegstreamer` uses only the runtime's own plugins.

Tested: the real import from "Evaluation environment for Windows games 3.0" (`RealD3DMetalImportTests`, `RUNTIMEKIT_GPTK_DMG`), and a forged framework is refused.

## Graphics backends

A runtime declares the backends it can provide (`supportedGraphicsBackends`). Our Wine build keeps Wine's own Direct3D (`wined3d`) as its built in DLLs and DXMT's `d3d11`, `dxgi` and `d3d10core` in `lib/dxmt/`, marked as ordinary (native) DLLs (`Spikes/wine-build/install-dxmt.sh`). So `WineRuntime` offers `wined3d` always, and `dxmt` when `lib/dxmt` exists.

`applyLaunchSettings(_:in:)` runs before every launch. Besides graphics, it switches off Wine's crash dialog (`HKCU\Software\Wine\WineDbg`, `ShowCrashDialog` = 0), because the app reports crashes itself:

1. Refuses backends the runtime lacks and unsafe program names (letters, digits, space, `.`, `_`, `(`, `)`, `-`, ending `.exe`).
2. If any program uses DXMT, copies DXMT's DLLs into the prefix's `system32` (64 bit) and `syswow64` (32 bit).
3. Writes `C:\windows\temp\susi-launch-settings.reg`: Wine's `DllOverrides` for the three DLLs set to `builtin` (wined3d, D3DMetal) or `native` (DXMT) for the default backend, and `d3d12`/`d3d12core` switched off for DXMT (DXMT has no Direct3D 12; games that probe it, such as the Wukong benchmark, otherwise crash and fall back to Direct3D 11 once it is missing) and `builtin` otherwise, plus `AppDefaults\<program>\DllOverrides` for each override. Overrides written last time (listed in the prefix's `.susi-graphics-programs`) are deleted first, so removed overrides never linger.
   It also switches sound off for `steam.exe` only (ADR 0040).
4. Imports it with `wine regedit /S`.

Per program settings are how one game can use two backends: Superposition's launcher needs wined3d (DXMT lacks `IDXGIKeyedMutex`, which its interface uses) while the benchmark needs DXMT (`docs/GAME_TESTS.md`).

## Process runner details

* The child gets the environment from `ProcessEnvironment`: the app's own without host settings that change Windows behaviour, with the command's environment on top. A stray `NoDefaultCurrentDirectoryInExePath` once stopped Superposition's starter from finding its launcher.
* Standard output and error go to two temporary files (readable only by the user, deleted afterwards) and are read when the process ends. Pipes are not used: a program the command starts can keep a pipe open long after the command itself has ended, and reading the pipe then never finishes. That happened when Steam was asked to start a game: a Wine helper the request started kept the pipe open. Files also mean a chatty program cannot fill a pipe and hang.
* Timeouts are checked every 20 ms; on timeout the process is terminated and `timedOut` is thrown.
* Output that is not valid UTF-8 is read as ISO Latin 1, so it is never lost.

## Detection

`WineRuntimeDetector` looks at each search folder, its direct children, and `Contents/Resources/wine` inside each (the layout of WineHQ's app bundles). A folder counts as a Wine installation when `bin/wine` and `bin/wineserver` are executable.

## Windows components

Two components so far (`THIRD_PARTY.md`):

* `vcrun2022`, Microsoft's Visual C++ Redistributable 2015 to 2022 in both x64 and x86 (approved by the maintainer on 2026-10-14).
* `winemono`, Wine Mono 10.4.1, the open source .NET Framework replacement that Wine 11.0 expects (`MONO_VERSION` in Wine's source), from `dl.winehq.org` (approved on 2026-10-15). It is a Windows Installer package, installed with `wine msiexec /i Z:\… /qn`. Once it is in a prefix, that prefix's launches stop disabling `mscoree`, so .NET games can start (the Wukong benchmark needs it); prefixes without it keep `mscoree,mshtml=` so Wine never asks to install Mono.

* **Download:** only HTTPS addresses on `download.visualstudio.microsoft.com` and `dl.winehq.org` are accepted. The pinned addresses are the fixed files behind Microsoft's `aka.ms/vs/17/release/vc_redist.*.exe` links (those short links always point to the newest file, which would break the hash). The file is checked against the pinned SHA 256; a wrong file is deleted and reported, with a suggestion to update Susi. A cached file with the right hash is reused, so the download happens once.
* **Install:** `installComponent` runs each installer with `/install /quiet /norestart` in the game's prefix (10 minute limit). Exit codes 0, 1638 (a newer version is already there) and 3010 (restart needed, which Wine does not need) count as success. Then `wineserver -w`.
* **Make Wine use it:** Wine keeps loading its own `msvcp140.dll` even after Microsoft's is installed (checked with `WINEDEBUG=+loaddll`). Like winetricks, `installComponent` imports `susi-components.reg`, which sets the component's DLLs (`msvcp140`, `vcruntime140`, `concrt140` and the rest) to `native,builtin` in `HKCU\Software\Wine\DllOverrides`. The per launch graphics settings only touch the Direct3D DLLs, so the two never overwrite each other.
* **Remember it:** installed component IDs are listed in the prefix's `.susi-components`, which is part of `configurationFileNames`, so a backup and restore keeps the list and the registry in step.

Both Microsoft installers are 32 bit programs; unlike the 32 bit Inno Setup installer in `docs/GAME_TESTS.md`, they run fine under Wine's WoW64 (about 3 seconds each).

## Tests

Unit tests use `FakeProcessRunner`, so they never depend on what is installed. `FoundationProcessRunnerTests` use real system programs (`echo`, `false`, `env`, `sleep`). `InstalledWineTests` checks a real Wine installation only when `RUNTIMEKIT_WINE` is set:

```bash
RUNTIMEKIT_WINE="$HOME/Wine/wine-11.0-dxmt-exports" swift test --package-path Packages/RuntimeKit --filter InstalledWineTests
```

On 2026-10-12 it passed for our own Wine build and the WineHQ 11.0 build.

`RealComponentTests` downloads the Visual C++ Redistributable from Microsoft, installs it into a new prefix and checks that Wine then loads Microsoft's `msvcp140.dll` (`native`); it also downloads Wine Mono from WineHQ and installs it (`C:\windows\mono\mono-2.0` exists afterwards). It needs the network, so it also needs `RUNTIMEKIT_DOWNLOADS=1`; the Visual C++ test passed on 2026-10-14 in about 50 seconds, the Wine Mono test on 2026-10-15 in about 64 seconds:

```bash
RUNTIMEKIT_WINE="$HOME/Wine/wine-11.0-dxmt-exports" RUNTIMEKIT_DOWNLOADS=1 swift test --package-path Packages/RuntimeKit --filter RealComponentTests
```
