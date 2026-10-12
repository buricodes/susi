# LaunchKit

Launches a game, supervises it, captures its output and stops it cleanly (roadmap item P1.8; FR-LCH-01 to FR-LCH-06). Depends on every kit.

## Types

| Type | Purpose |
|---|---|
| `LaunchSupervisor` | Actor that runs the launch pipeline and owns every running session |
| `LaunchRequest` | A game ID, its `ValidatedProfile` and the game folder |
| `LaunchStart` | What `launch` returns after the startup period: `running` or `finished` with an outcome, plus the log folder |
| `LaunchOutcome` | `exited(code:)`, `crashed(signal:)` or `stoppedByUser`, with a basic `FailureCategory` and, for aborts (exit code 3) and crashes, a plain English explanation |
| `LaunchPhase` | `creatingEnvironment`, `updatingEnvironment` or `startingGame`, reported while launching |
| `LaunchRecord` | `launch.json` in the launch's log folder |
| `ProcessLauncher`, `RunningProcess`, `FoundationProcessLauncher` | Starts a long running process and streams its output into redacted log files |
| `LaunchError` | Errors with plain English messages, conforming to `UserFacingError` |

## Pipeline

`LaunchSupervisor.launch(_:)` follows `docs/ARCHITECTURE.md` section 4.5:

1. Refuse if the game is already running or still being launched (a second Play during setup is refused too).
2. Health check the runtime; an unhealthy runtime stops here with its own error and suggestions. Nothing is created.
3. Build the Windows program from the profile: executable and working directory resolved inside the game folder (default working directory: the executable's folder, as Windows games expect), arguments, allowlisted environment, and DLL overrides turned into Wine's `WINEDLLOVERRIDES` format (`d3d11=b;dxgi=n,b`, sorted). A missing executable stops here.
4. Ensure the game's prefix exists and belongs to this runtime (`PrefixKit`). A new prefix is reported as the `creatingEnvironment` phase. An existing prefix that Wine would update (for example after switching Wine builds) is updated now, reported as `updatingEnvironment`, so the slow update never counts towards the game's startup period. Then `startingGame` is reported. Phases go to the optional `onPhase` callback of `launch(_:onPhase:)`.
5. Ask the runtime for the command (`wine <executable> …` with `WINEPREFIX`).
6. Create the launch log folder and save `launch.json` with the redacted command.
7. Start the process, streaming standard output and error line by line through the `Redactor` into `stdout.log` and `stderr.log` (FR-LCH-04).
8. Record the runtime version as last used by the prefix.
9. Wait for the startup period (5 seconds by default), checking every 50 ms. Still alive at the end means `running`; exiting earlier means `finished` with the outcome.

**`running` never means the game works** (FR-LCH-03; `CLAUDE.md` golden rule 1). It only means the process was still alive after the startup period.

## Stopping and cleaning up

* `stop(_:)` asks the runtime to end every Wine process in the game's prefix (`wineserver -k`), then terminates the launched process. That covers stuck games and child processes the game started (FR-LCH-02, FR-LCH-05).
* When the process ends for any reason, the supervisor flushes the logs, updates `launch.json` with the end time and outcome, and removes the session, so nothing is left behind (FR-LCH-06).
* Finishing must always complete, even if the disk is full, so failures to flush logs or update `launch.json` at that point are ignored rather than leaving a session stuck. Failures earlier in the pipeline are reported.

## Design notes

* **Why polling for the startup period.** Racing "process ended" against "timer fired" in a task group does not work: a task group waits for all its tasks, and "process ended" never finishes while the game runs. `launch` would hang for the whole game. The supervisor instead polls a small table of outcomes that is only filled while a launch is in its startup period, so an old result can never be mistaken for a new launch's.
* **Graphics backend.** The profile's `graphics.backend` is recorded but not yet acted on: our Wine build already uses DXMT for Direct3D 10 and 11. Choosing between backends per game is roadmap item P2.2.

## Tests

Unit tests use `FakeRuntime` and `FakeLauncher`, which can act out a game that exits at once, crashes or runs until stopped. `FoundationProcessLauncherTests` use real `echo` and `sleep`. `RealLaunchTests` runs the whole pipeline with real Wine and the Direct3D 11 triangle fixture when `RUNTIMEKIT_WINE` is set (after `make fixtures`):

```bash
RUNTIMEKIT_WINE="$HOME/Wine/wine-11.0-dxmt-exports" swift test --package-path Packages/LaunchKit --filter RealLaunchTests
```

On 2026-10-12 it passed in 29 seconds: prefix created, triangle running after startup, exit code 0.
