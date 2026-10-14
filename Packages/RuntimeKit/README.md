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
| `ProcessEnvironment` | Builds every child process's environment: the app's own, minus host settings that change Windows behaviour (`NoDefaultCurrentDirectoryInExePath`, any `WINE…`), plus the command's settings |

## Health check

`WineRuntime.healthCheck()` runs these steps in order and stops at the first problem:

1. `bin/wine` and `bin/wineserver` exist and are executable, otherwise `missingFiles`.
2. Rosetta 2 works: `/usr/bin/arch -x86_64 /usr/bin/true` must succeed, otherwise `rosettaMissing` with the install command as a suggested action.
3. The architecture is read from the first bytes of `bin/wine` (Mach-O header; thin and universal files).
4. `wine --version` must print `wine-<version>`. A process killed by a signal before printing anything is reported as `blockedByMacOS`, because that is what Gatekeeper does to unapproved builds (seen in Phase 0); the suggested action points to System Settings. The app never bypasses Gatekeeper itself (`SECURITY.md` T9).

## Commands

* **Launching:** `makeCommand(running:prefix:)` returns `wine <executable> <arguments…>` with `WINEPREFIX` set. `WINEPREFIX` always wins over the program's own environment, so nothing can point a game at another game's prefix. `WINEDLLOVERRIDES` always starts with `mscoree,mshtml=`, followed by the program's own overrides, so Wine never prompts to install its optional .NET (Mono) or browser (Gecko) add ons.
* **Updates:** `prefixNeedsUpdate(_:)` repeats Wine's own check from `programs/wineboot/wineboot.c`: the prefix's `.update-timestamp` must hold the modification time, in seconds, of the runtime's `share/wine/wine.inf`. A missing file or a different time means Wine would update the prefix at the next start, which happens after switching Wine builds; `disable` turns updates off. `updatePrefix(at:)` runs `wineboot --update` then `wineserver -w`, with the add ons disabled.
* **Stopping:** `terminateProcesses(in:)` runs `wineserver -k` for that prefix, ending every Wine process in it, including stuck ones and anything the game started.
* **Settings files:** `configurationFileNames` lists the files in a prefix that hold its settings, for backups (PrefixKit): `system.reg`, `user.reg`, `userdef.reg`, `.update-timestamp` and `.susi-graphics-programs`.
* **New prefixes:** `initialisePrefix(at:)` runs `wine wineboot --init`, then `wineserver -w` to wait until Wine has finished, with the add ons disabled.

## Graphics backends

A runtime declares the backends it can provide (`supportedGraphicsBackends`). Our Wine build keeps Wine's own Direct3D (`wined3d`) as its built in DLLs and DXMT's `d3d11`, `dxgi` and `d3d10core` in `lib/dxmt/`, marked as ordinary (native) DLLs (`Spikes/wine-build/install-dxmt.sh`). So `WineRuntime` offers `wined3d` always, and `dxmt` when `lib/dxmt` exists.

`applyLaunchSettings(_:in:)` runs before every launch. Besides graphics, it switches off Wine's crash dialog (`HKCU\Software\Wine\WineDbg`, `ShowCrashDialog` = 0), because the app reports crashes itself:

1. Refuses backends the runtime lacks and unsafe program names (letters, digits, space, `.`, `_`, `(`, `)`, `-`, ending `.exe`).
2. If any program uses DXMT, copies DXMT's DLLs into the prefix's `system32` (64 bit) and `syswow64` (32 bit).
3. Writes `C:\windows\temp\susi-launch-settings.reg`: Wine's `DllOverrides` for the three DLLs set to `builtin` (wined3d) or `native` (DXMT) for the default backend, plus `AppDefaults\<program>\DllOverrides` for each override. Overrides written last time (listed in the prefix's `.susi-graphics-programs`) are deleted first, so removed overrides never linger.
4. Imports it with `wine regedit /S`.

Per program settings are how one game can use two backends: Superposition's launcher needs wined3d (DXMT lacks `IDXGIKeyedMutex`, which its interface uses) while the benchmark needs DXMT (`docs/GAME_TESTS.md`).

## Process runner details

* The child gets the environment from `ProcessEnvironment`: the app's own without host settings that change Windows behaviour, with the command's environment on top. A stray `NoDefaultCurrentDirectoryInExePath` once stopped Superposition's starter from finding its launcher.
* Standard output and error are read concurrently while the process runs, so a chatty program cannot fill a pipe and hang.
* Timeouts are checked every 20 ms; on timeout the process is terminated and `timedOut` is thrown.
* Output that is not valid UTF-8 is read as ISO Latin 1, so it is never lost.

## Detection

`WineRuntimeDetector` looks at each search folder, its direct children, and `Contents/Resources/wine` inside each (the layout of WineHQ's app bundles). A folder counts as a Wine installation when `bin/wine` and `bin/wineserver` are executable.

## Tests

Unit tests use `FakeProcessRunner`, so they never depend on what is installed. `FoundationProcessRunnerTests` use real system programs (`echo`, `false`, `env`, `sleep`). `InstalledWineTests` checks a real Wine installation only when `RUNTIMEKIT_WINE` is set:

```bash
RUNTIMEKIT_WINE="$HOME/Wine/wine-11.0-dxmt-exports" swift test --package-path Packages/RuntimeKit --filter InstalledWineTests
```

On 2026-10-12 it passed for our own Wine build and the WineHQ 11.0 build.
