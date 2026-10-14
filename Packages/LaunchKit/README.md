# LaunchKit

Launches a game, supervises it, captures its output and stops it cleanly (roadmap item P1.8; FR-LCH-01 to FR-LCH-06), and runs game installers (roadmap item P1.10; FR-INS-01 to FR-INS-05). Depends on every kit.

## Types

| Type | Purpose |
|---|---|
| `LaunchSupervisor` | Actor that runs the launch pipeline and owns every running session |
| `LaunchRequest` | A game ID, its `ValidatedProfile` and the game folder |
| `LaunchStart` | What `launch` returns after the startup period: `running` or `finished` with an outcome, plus the log folder |
| `LaunchOutcome` | `exited(code:)`, `crashed(signal:)`, `programCrashed` or `stoppedByUser`, with a basic `FailureCategory` and, for aborts (exit code 3) and crashes, a plain English explanation |
| `LaunchPhase` | `creatingEnvironment`, `updatingEnvironment` or `startingGame`, reported while launching |
| `LaunchRecord` | `launch.json` in the launch's log folder |
| `ProcessLauncher`, `RunningProcess`, `FoundationProcessLauncher` | Starts a long running process and streams its output into redacted log files |
| `LaunchError` | Errors with plain English messages, conforming to `UserFacingError` |
| `GameInstaller` | Actor that runs a Windows installer in a new prefix, finds what it installed, and cleans up on failure or cancellation |
| `InstallPhase`, `InstallError` | Installer progress and errors |
| `SteamClient` | Everything the app knows about the Steam client: reserved `steam` identifier, Valve's installer address and host, `/S`, the client's path in the prefix and its graphics (ADR 0011) |
| `SteamUpdateWatchdog` | Reads only the update progress lines of Steam's `bootstrap_log.txt` and reports a stall after 90 seconds without progress, or a finished update |
| `InnoSetupUnpacker` | Unpacks Inno Setup installers with innoextract instead of running them |
| `WindowsExecutableInspector` | Reads a Windows program's architecture from its PE header (32 or 64 bit) and recognises already installed games by engine files beside it: `<name>_Data` or `UnityPlayer.dll` (Unity), `<name>.pck` (Godot), `Engine` (Unreal) |
| `LoggedProcess`, `ProcessStarter` | Shared by launches and installs: create the log folder, start the process with redacted logging, flush the logs when it ends |

## Pipeline

`LaunchSupervisor.launch(_:)` follows `docs/ARCHITECTURE.md` section 4.5:

1. Refuse if the game is already running or still being launched (a second Play during setup is refused too).
2. Health check the runtime; an unhealthy runtime stops here with its own error and suggestions. Nothing is created.
3. Build the Windows program from the profile: executable and working directory resolved inside the game folder (default working directory: the executable's folder, as Windows games expect), arguments, allowlisted environment, and DLL overrides turned into Wine's `WINEDLLOVERRIDES` format (`d3d11=b;dxgi=n,b`, sorted). A missing executable stops here.
4. Ensure the game's prefix exists and belongs to this runtime (`PrefixKit`). A new prefix is reported as the `creatingEnvironment` phase. An existing prefix that Wine would update (for example after switching Wine builds) is updated now, reported as `updatingEnvironment`, so the slow update never counts towards the game's startup period. Then `startingGame` is reported. Phases go to the optional `onPhase` callback of `launch(_:onPhase:)`.
5. Install any Windows components the profile lists in `dependencies` that the prefix does not have yet, reported as `installingComponent` (download through `ComponentSource`, then `CompatibilityRuntime.installComponent`). A failure stops the launch with a "missing Windows component" error. Components already installed are skipped, so this happens once per prefix.
6. Apply the profile's graphics settings (`graphics.backend` and `graphics.programOverrides`) with `applyLaunchSettings`, then ask the runtime for the command (`wine <executable> …` with `WINEPREFIX`).
7. Create the launch log folder and save `launch.json` with the redacted command.
8. Start the process, streaming standard output and error line by line through the `Redactor` into `stdout.log` and `stderr.log` (FR-LCH-04).
9. Record the runtime version as last used by the prefix.
10. Wait for the startup period (5 seconds by default), checking every 50 ms. Still alive at the end means `running`; exiting earlier means `finished` with the outcome.

**`running` never means the game works** (FR-LCH-03; `CLAUDE.md` golden rule 1). It only means the process was still alive after the startup period.

## Stopping and cleaning up

* `stop(_:)` asks the runtime to end every Wine process in the game's prefix (`wineserver -k`), then terminates the launched process. That covers stuck games and child processes the game started (FR-LCH-02, FR-LCH-05).
* When the process ends, the supervisor asks `DiagnosticsKit.LogClassifier` whether the error log reports a crash (Wine's `wine: Unhandled` line); if a crash is reported (for example in a launcher the game's starter ran), the outcome is `programCrashed` even when the main program exited normally. Superposition's starter once exited with 0 while the launcher it started crashed.
* When the process ends for any reason, the supervisor flushes the logs, updates `launch.json` with the end time and outcome, and removes the session, so nothing is left behind (FR-LCH-06).
* Finishing must always complete, even if the disk is full, so failures to flush logs or update `launch.json` at that point are ignored rather than leaving a session stuck. Failures earlier in the pipeline are reported.

## Installing

`GameInstaller.install(_:for:onPhase:)`:

1. Refuses a second install of the same game and a missing installer file; checks the runtime is healthy.
2. Creates a **new** prefix for the game (`creatingEnvironment`). If the game already has a prefix this fails, and the existing prefix is never touched.
3. Lists every `.exe` already in the prefix's `Program Files` folders, then runs the installer (`runningInstaller`) with its own folder as the working directory, logging its output like a launch. Installers are interactive, so there is no time limit.
4. On exit code 0, ends any processes the installer left behind and returns the programs that are **new** since step 3, without uninstallers or setup helpers (`unins…`, `setup…`, `vcredist…` and similar), shallowest first.
5. On any failure, a non zero exit or cancellation, deletes the new prefix through `PrefixManager`'s confirmation flow, so nothing half installed is left (FR-INS-05).

**Inno Setup installers are unpacked, not run**, when innoextract is installed (`/opt/homebrew/bin` or `/usr/local/bin`). Wine crashes partway through some 32 bit Inno Setup installers on macOS, in every Wine build we tried (`docs/GAME_TESTS.md`), and Inno Setup is what GOG and many free games use. After step 2, `innoextract --info` decides; for an Inno Setup installer the files of its main component (`app`) are extracted to a scratch folder and moved to `C:\Program Files\<game id>` in the new prefix (the `unpacking` phase), and step 4's detection runs as usual. Anything the installer would have done beyond copying those files, such as installing Microsoft runtimes, is skipped. Other installers, or no innoextract, use the normal path. A failed unpack removes the prefix like a failed installer.

`cancel(_:)` works at any point: before the installer starts it stops it from starting; while it runs it ends every process in the prefix.

**Why compare before and after rather than file dates.** Wine's `CopyFile`, like many installers, keeps the source file's dates, including its creation date, so a freshly installed game can look years old. The first real install test found this.

**Installer options.** `install(_:for:arguments:)` passes options to installers that are run (not unpacked), for example `/S` for Steam's silent install.

## Design notes

* **Why polling for the startup period.** Racing "process ended" against "timer fired" in a task group does not work: a task group waits for all its tasks, and "process ended" never finishes while the game runs. `launch` would hang for the whole game. The supervisor instead polls a small table of outcomes that is only filled while a launch is in its startup period, so an old result can never be mistaken for a new launch's.
* **Graphics backends** are chosen per game and per program before every launch (`RuntimeKit` README, Graphics backends).

## Tests

Unit tests use `FakeRuntime` and `FakeLauncher`, which can act out a game that exits at once, crashes or runs until stopped. `FoundationProcessLauncherTests` use real `echo` and `sleep`. `RealLaunchTests` runs the whole pipeline with real Wine and the Direct3D 11 triangle fixture, and `RealInstallTests` installs `fixture-installer.exe` and launches what it installed, when `RUNTIMEKIT_WINE` is set (after `make fixtures`):

```bash
RUNTIMEKIT_WINE="$HOME/Wine/wine-11.0-dxmt-exports" swift test --package-path Packages/LaunchKit --filter 'RealLaunchTests|RealInstallTests'
```

On 2026-10-12 both passed: the triangle ran after startup and exited with 0 (about 30 seconds); the fixture installer installed exactly one program, which launched and printed its marker (about 22 seconds).
