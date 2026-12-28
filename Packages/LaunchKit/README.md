# LaunchKit

Launches a game, supervises it, captures its output and stops it cleanly (roadmap item P1.8; FR-LCH-01 to FR-LCH-06), and runs game installers (roadmap item P1.10; FR-INS-01 to FR-INS-05). Depends on every kit.

## Types

| Type | Purpose |
|---|---|
| `LaunchSupervisor` | Actor that runs the launch pipeline and owns every running session |
| `LaunchRequest` | A game ID, its `ValidatedProfile`, the game folder and whether to show Apple's Metal performance overlay (`MTL_HUD_ENABLED=1`) |
| `LaunchStart` | What `launch` returns after the startup period: `running` or `finished` with an outcome, plus the log folder |
| `LaunchOutcome` | `exited(code:)`, `crashed(signal:)`, `programCrashed` or `stoppedByUser`, with a basic `FailureCategory` and, for aborts (exit code 3) and crashes, a plain English explanation |
| `LaunchPhase` | `creatingEnvironment`, `updatingEnvironment` or `startingGame`, reported while launching |
| `LaunchRecord` | `launch.json` in the launch's log folder |
| `ProcessLauncher`, `RunningProcess`, `FoundationProcessLauncher` | Starts a long running process and streams its output into redacted log files |
| `LaunchError` | Errors with plain English messages, conforming to `UserFacingError` |
| `GameInstaller` | Actor that runs a Windows installer in a new prefix, finds what it installed, and cleans up on failure or cancellation |
| `InstallPhase`, `InstallError` | Installer progress and errors |
| `SteamClient` | Everything the app knows about the Steam client: reserved `steam` identifier, Valve's installer address and host, `/S`, the client's path in the prefix and its graphics (ADR 0011) |
| `SteamLibrary`, `SteamGame`, `OwnedSteamGame` | Reads the games installed through Steam from its manifests: app id, name, install folder and main program only (ADR 0012); and the games in the signed in account's library that Steam has cached, by app id and name (ADR 0028) |
| `EpicLibrary`, `EpicGame` | Reads the games in the Epic account's catalogue cache and which are installed, with their cover addresses and launcher addresses for Play and Install (ADR 0028) |
| `EpicText` | Repairs titles and descriptions in which Epic's launcher replaced signs such as ™ and ’ with a question mark |
| `WindowsTool` | Opens Task Manager, Wine Settings, Uninstall Programs or Game Controllers in one Windows environment (ADR 0034) |
| `EpicController`, `EpicError` | Hands a `com.epicgames.launcher://` address to the Epic Games Launcher in its prefix (ADR 0028) |
| `SteamGameDetails`, `SteamAchievement` | Reads what Steam saved about one game for the most recently used account: achievements (count, recently unlocked, still to get, with picture addresses on Steam's image server), developers, publishers, a plain text description and play time (ADR 0028) |
| `SteamAppInfo`, `SteamStoreFacts` | Reads each app's name, type and store facts (developers, publishers, series, release date, Metacritic score, Steam review summary, controller support, genres, features, language count) from Steam's binary cache: the `appcache/appinfo/` folder of small files Steam has used since December 2026, or the older single `appcache/appinfo.vdf` in both its formats, checking every length (ADR 0028) |
| `SteamArtwork` | Finds the cover (`library_600x900.jpg`) or page header (`library_hero.jpg`) Steam cached for an app id in its `appcache/librarycache` folder; reads only those two names and nothing outside the cache, even through links (ADR 0023). Also gives the public address of an app's cover on Steam's image server (ADR 0028) |
| `SteamStorePage` | Builds the address of a game's public Steam store data and reads its short description, genres, screenshots and facts (`SteamStoreDetails`), accepting pictures only from Steam's image hosts (ADR 0033) |
| `SteamAntiCheat` | Reads the kernel level anti cheat notice from a game's public Steam store page (ADR 0033) |
| `SteamController` | Asks the running Steam client to start a game (`-applaunch`), open a `steam://` address such as a store page or an install, or quit (`-shutdown`), tells whether Steam or a game is running, and stops a game without stopping Steam |
| `SteamError` | Steam problems with plain English messages and suggestions |
| `WindowsProcessList` | Finds the user's own processes whose command line starts with given paths (`/bin/ps -x`), which is how Wine shows Windows programs, with each one's total processor time |
| `FreezeWatchdog` | Decides from processor time samples whether a running game looks frozen: after 45 seconds of start up, less than 5% of one processor core over the last minute (ADR 0016) |
| `WindowsPath` | Turns `C:\…` paths into folders inside a prefix and back, refusing other drives and `..`, and gives the forms Wine shows a folder's programs under (`C:\…` inside the prefix, `Z:\…` anywhere on the Mac, and the Mac path itself, which is what `ps` shows for a program Wine was given a Mac path for) |
| `InstalledProgramFinder` | Lists `.exe` files under a folder and picks a game's main program, leaving out uninstallers, setup helpers and crash reporters, and preferring Unreal Engine's real program (`…-Shipping.exe`) over the small launcher beside it |
| `SteamUpdateWatchdog` | Reads only the update progress lines of Steam's `bootstrap_log.txt` and reports a stall after 90 seconds without progress, or a finished update |
| `SteamContentLog`, `SteamDownload` | Reads the end of Steam's `content_log.txt` and works out each download's state, amount, speed and time left (ADR 0036) |
| `InnoSetupUnpacker` | Unpacks Inno Setup installers with innoextract instead of running them |
| `WindowsExecutableInspector` | Reads a Windows program's architecture from its PE header (32 or 64 bit), its size and a suggested name (`WindowsProgramName`), and guesses whether it is an installer from its name and its installer sections |
| `WindowsProgramName` | Finds a readable name: the product name in the program's version information, or else its file name without words such as setup, version numbers and `x64` |
| `DownloadedPrograms`, `DownloadedProgram` | Lists the five newest `.exe` and `.msi` files directly inside a folder; reads nothing else (ADR 0035) |
| `PEResources` | Bounds checked reader of a program's resource tables, shared by `PEIcon` and `WindowsProgramName` |
| `GameInspector`, `GameInspection` | Looks at a game without running it (ADR 0015): its engine from files beside it (`<name>_Data` or `UnityPlayer.dll` for Unity, `<name>.pck` for Godot, `Engine` or a `…-Shipping.exe` name for Unreal), the graphics interfaces it imports (DirectX 9, 11 and 12, Vulkan, OpenGL; for Unity also those of `UnityPlayer.dll`; for Unreal a `D3D12` folder means DirectX 12), and whether it imports .NET (`mscoree.dll`) or Visual C++ libraries it does not ship itself |
| `PEFile` | The shared, bounds checked reader of a Windows program's headers: sections, data directories, address to file offset, and fixed size reads by seeking, never loading the file |
| `PEIcon` | Reads a program's first icon group from its resources and returns it as `.ico` data for macOS: at most 512 entries per resource table, 16 images and 1 MB per image; anything damaged gives no icon |
| `PEImports` | Reads the names of the libraries a Windows program imports (import and delayed import tables) by seeking through the file: at most 1024 entries, names of at most 256 printable characters, and every offset checked, so a damaged or hostile file gives an empty list |
| `GameSetupAdvisor`, `SetupAdvice` | Turns an inspection into starting settings: DXMT when the game can use DirectX 11, D3DMetal for DirectX 12 only games when it is imported (otherwise Wine's own), Wine's own for older or other interfaces, nothing when nothing was found; plus Visual C++ 2015 to 2022 and Wine Mono when needed. `backends` gives every useful choice in order and `nextBackend` the first one not yet tried. `launchArguments` adds `-dx12` for Unreal Engine games on D3DMetal unless a graphics option (`-dx11`, `-dx12`, `-d3d11`, `-d3d12`, `-vulkan`, `-opengl`) is already there: Unreal games often keep Direct3D 12 off in their own settings and then used D3DMetal's Direct3D 11 |
| `LoggedProcess`, `ProcessStarter` | Shared by launches and installs: create the log folder and start the process with redacted logging |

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
* When the process ends, Susi waits at most 2 more seconds for its output before reporting the launch as stopped: a program it started (for example a Steam web helper left behind) can keep the output pipes open for ever, and waiting for them kept a launch at "Stopping…". The pipes stay open and are still read in the background until every program holding them has closed them, and that late output still goes into the same redacted logs, up to their size limit. Each log file is closed when its pipe ends, not when the first program exits. A pipe nobody reads fills up and freezes the next program that writes to it, and a pipe whose reading end was closed fails every write. This matters for launchers that restart themselves, such as the Epic Games Launcher a few seconds after Susi starts it: every program they start afterwards still writes to Susi's pipes.
* When the process ends for any reason, the supervisor updates `launch.json` with the end time and outcome, and removes the session, so nothing is left behind (FR-LCH-06).
* Finishing must always complete, even if the disk is full, so failures to write logs or update `launch.json` at that point are ignored rather than leaving a session stuck. Failures earlier in the pipeline are reported.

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

**Installer packages.** `.msi` files are opened with Wine's `msiexec` (`WindowsInstallerPackage`, ADR 0031). Programs installed into the Windows user's `AppData/Local`, except `Temp`, are found too.

**Apps.** `LaunchRequest.opensFromDesktop` starts a program with Wine's `start /wait /unix`, and `ChromiumApp` recognises apps that need `--in-process-gpu`. ADR 0031 explains both.

**Installer options.** `install(_:for:arguments:)` passes options to installers that are run (not unpacked), for example `/S` for Steam's silent install.

## Steam games

ADR 0012 explains the choices; in short:

* **Finding them.** `SteamLibrary.installedGames(in:)` reads `steamapps/libraryfolders.vdf` and every `steamapps/appmanifest_<id>.acf` in each library on `C:`. Only `appid`, `name` and `installdir` are used, and nothing from these files is logged. Unsafe values are skipped: files over 1 MB, malformed files, ids that are not positive numbers, names with control characters (long names are shortened to 120 characters), install folders that are not one plain folder name or that lead outside `steamapps/common` through a link, libraries on other drives or with `..`. Steam's own tools (Steamworks Common Redistributables) and folders without a Windows program are left out.
* **Starting them.** `SteamController.requestLaunch(appID:arguments:)` runs `steam.exe -applaunch <id> <launch options>` in Steam's prefix, so Steam checks ownership and updates as usual (FR-STM-07). It waits until Steam is ready (its web helper is running), at most two minutes: a request sent while Steam is still starting starts a second copy of Steam. The second `steam.exe` hands the request to the running Steam and exits at once.
* **Following them.** A game is running while any of the user's processes has a command line in the game's folder (Wine shows Windows programs by their Windows path). `ps -x` lists only the user's own processes; the list is matched in memory and never logged, because command lines can hold private values (Steam's web helper gets the account's Steam id). `waitUntilRunning` gives Steam five minutes, enough for an update or a first start.
* **Stopping them.** `stop(installFolder:)` sends SIGTERM to the game's processes, then SIGKILL to any still there after 10 seconds. Steam keeps running.
* **Quitting Steam.** `requestShutdown()` runs `steam.exe -shutdown`. Closing Steam's window or pressing ⌘Q only hides it.

## Design notes

* **Why polling for the startup period.** Racing "process ended" against "timer fired" in a task group does not work: a task group waits for all its tasks, and "process ended" never finishes while the game runs. `launch` would hang for the whole game. The supervisor instead polls a small table of outcomes that is only filled while a launch is in its startup period, so an old result can never be mistaken for a new launch's.
* **Graphics backends** are chosen per game and per program before every launch (`RuntimeKit` README, Graphics backends).

## Tests

Unit tests use `FakeRuntime` and `FakeLauncher`, which can act out a game that exits at once, crashes or runs until stopped. `FoundationProcessLauncherTests` use real `echo` and `sleep`. `RealLaunchTests` runs the whole pipeline with real Wine and the Direct3D 11 triangle fixture, and `RealInstallTests` installs `fixture-installer.exe` and launches what it installed, when `RUNTIMEKIT_WINE` is set (after `make fixtures`):

```bash
RUNTIMEKIT_WINE="$HOME/Wine/wine-11.0-dxmt-exports" swift test --package-path Packages/LaunchKit --filter 'RealLaunchTests|RealInstallTests'
```

On 2026-10-12 both passed: the triangle ran after startup and exited with 0 (about 30 seconds); the fixture installer installed exactly one program, which launched and printed its marker (about 22 seconds).

`SteamLibraryTests`, `SteamKeyValuesTests` and `SteamControllerTests` use small fake prefixes and a fake `ps`, including malicious manifests. `RealSteamTests` starts the real Steam client in a prefix where the user has signed in, asks it to start an installed game, waits for the game, stops it and quits Steam, cleaning up even when a step fails:

```bash
RUNTIMEKIT_WINE="$HOME/Wine/wine-11.0-dxmt-exports" \
LAUNCHKIT_STEAM_PREFIX="$HOME/Library/Application Support/dev.susi.app/Prefixes/steam/wine" \
LAUNCHKIT_STEAM_APP_ID=2709570 swift test --package-path Packages/LaunchKit --filter RealSteamTests
```

On 2026-10-15 it passed in about 25 seconds with Supermarket Together (app 2709570).

`RealFreezeTests` runs the `gui-window` fixture (idle) and the `d3d11-triangle` fixture (drawing) in a throwaway prefix and checks that `FreezeWatchdog`, with a short window, calls the first frozen and the second busy:

```bash
RUNTIMEKIT_WINE="$HOME/Wine/wine-11.0-dxmt-exports" swift test --package-path Packages/LaunchKit --filter RealFreezeTests
```

On 2026-10-16 it passed in about 20 seconds. Its first run found that `ps` shows a program started from a Mac path by that path, not as `Z:\…`.
