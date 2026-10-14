# Runtime evaluation spike (roadmap item P0.4)

Runs the three Windows test programs from `TestFixtures/WindowsPrograms/` inside a given Wine build and records what happened. Run it once per candidate runtime route from `docs/APPROACH.md` section 3.2, then copy the summary into `docs/FEASIBILITY.md` section 3.

Throwaway spike code (`docs/APPROACH.md` section 3.4): no tests, never imported by product code.

## Running it

```bash
Spikes/runtime-evaluation/run-fixtures.sh <path to wine binary> <route label>
```

Example:

```bash
Spikes/runtime-evaluation/run-fixtures.sh "$HOME/Wine/Wine Stable.app/Contents/Resources/wine/bin/wine" upstream-wine-11.0
```

The route label names the output folder, so use something like `upstream-wine-11.0` or `crossover-source-25.1`. Letters, digits, dots, dashes and underscores only.

To try a different Wine setting, put it in front of the command and give the run its own label. For example, Wine's Vulkan graphics renderer (Vulkan runs on Apple's Metal through MoltenVK):

```bash
WINE_D3D_CONFIG=renderer=vulkan Spikes/runtime-evaluation/run-fixtures.sh "$HOME/Wine/Wine Stable.app/Contents/Resources/wine/bin/wine" upstream-wine-11.0-vulkan
```

The summary records the `WINE_D3D_CONFIG` value used.

Watch the screen while it runs: two windows open for about 10 seconds each, and only you can confirm they looked right.

## Approving Wine in macOS

Community Wine builds are not signed and notarised by Apple, so Gatekeeper blocks them (`docs/FEASIBILITY.md` section 3). When blocked Wine is started from Terminal, macOS often kills it without showing any message, and the script stops with an explanation.

To approve it yourself:

1. In Finder, double click the Wine app (for example `Wine Stable.app`). macOS shows a message that it cannot be verified. Click **Done**.
2. Open **System Settings**, then **Privacy & Security**, scroll down and click **Open Anyway** next to the message about Wine. Confirm with your password or Touch ID.
3. Run the script again.

Approving is the maintainer's own decision for their own Mac. Our tools never strip quarantine attributes or bypass Gatekeeper (`CLAUDE.md` golden rule 7).

## What it does

1. Rebuilds the test programs with `Scripts/build-fixtures.sh` and saves their hashes.
2. Saves this Mac's details with `Scripts/check-environment.sh`.
3. Creates a brand new, empty Windows prefix (Wine's pretend `C:` drive) in a temporary folder, so earlier runs cannot affect the result. Allows up to 5 minutes. If the runtime has DXMT beside Wine's own Direct3D (`lib/dxmt/x86_64-windows`, our build since 2026-10-13), it copies DXMT's `d3d11`, `dxgi` and `d3d10core` into the prefix and sets them to native, as the app does for games using DXMT.
4. Runs each test program with a 60 second limit, saving its output, errors and exit code.
5. Prints a summary table and saves it as `summary.md`.
6. Stops every Wine process it started and deletes the temporary prefix. Logs are kept.

It never needs `sudo`, never changes macOS settings and never installs anything. Wine itself is not touched.

Wine's optional .NET (Mono) and web browser (Gecko) installers are switched off with `WINEDLLOVERRIDES="mscoree,mshtml="`. None of the test programs need them, and their pop up prompts would stall an unattended run.

## Output

Each run writes to `output/<date and time>-<route label>/`, which Git ignores:

| File | Contents |
|---|---|
| `summary.md` | Wine version, `WINE_D3D_CONFIG` value, graphics (DXMT or Wine's own), prefix result and one line per test program |
| `environment.md` | Output of `Scripts/check-environment.sh` |
| `fixtures.md` | Toolchain version and test program hashes |
| `prefix.stdout.log`, `prefix.stderr.log` | Output from creating the prefix |
| `<program>.stdout.log`, `<program>.stderr.log` | Output from each test program |
| `<program>.exit-code` | Exit code of each test program; 124 means it hit the time limit |

## Reading the results

| Result | Meaning |
|---|---|
| `passed` | Only for `console-hello`: exit code 0 and the exact expected line was printed |
| `exit code 0; confirm the window looked right` | The program reported success. Record it as working only if you saw the window show what `TestFixtures/README.md` describes |
| `failed, exit code N` | Look up `N` in the exit code table in `TestFixtures/README.md`, then check that program's `stderr.log` |
| `timed out after 60s` | The program hung or never started properly; check its `stderr.log` |

A process starting is never proof that something works (`CLAUDE.md` golden rule 1).

## Results log

Record each run here as well as in `docs/FEASIBILITY.md` section 3.

| Date | Route label | Wine version | How obtained | console-hello | gui-window | d3d11-triangle | Seen by eye | Notes |
|---|---|---|---|---|---|---|---|---|
| 2026-10-12 | upstream-wine-11.0 | wine-11.0 | `wine-stable-11.0_1-osx64` from WineHQ's macOS builds | passed | exit 0 | exit 5 (no feature level 11_0 over OpenGL) | GUI window seen | Run twice, identical |
| 2026-10-12 | upstream-wine-11.0-vulkan | wine-11.0 | As above, with `WINE_D3D_CONFIG=renderer=vulkan` | passed | exit 0 | exit 5 (no feature level 11_0 on Vulkan renderer) | Not watched | Vulkan renderer and MoltenVK confirmed active in log |
| 2026-10-12 | upstream-wine-11.0-dxmt-0.80 | wine-11.0 | Separate copy of the WineHQ app with DXMT v0.80 files added | passed | exit 0 | abort, exit 3 | Not watched | Feature level 11_0 reached; DXMT cannot find Wine's Mac driver exports |
| 2026-10-12 | winecx-24.0.7-dxmt-0.80 | wine-9.0 (SikarugirCX 24.0.7) | Sikarugir engine `WS12WineCX24.0.7_7` with DXMT v0.80 | exit 1 | exit 1 | exit 1 | n/a | Engine needs Sikarugir's wrapper libraries; abandoned |
| 2026-10-12 | own-wine-11.0 | wine-11.0 | Own build, `Spikes/wine-build/build-wine.sh`, no DXMT | passed | exit 0 | exit 13 (no device) | Not watched | Matches the WineHQ build |
| 2026-10-12 | own-wine-11.0-dxmt-0.80 | wine-11.0 | Own build with patch 0001 and DXMT v0.80 | passed | exit 0 | **exit 0** | Triangle seen, clean | First Direct3D 11 success |
| 2026-10-12 | own-wine-11.0-dxmt-0.80-clean-build | wine-11.0 | Clean rebuild from scratch with `build-wine.sh` (8 minutes) and `install-dxmt.sh` | passed | exit 0 | exit 0 | Triangle seen again | Scripts reproduce the result |
| 2026-10-14 | p28-input-audio-window | wine-11.0 | Own build `wine-11.0-dxmt-exports` (patches 0001 and 0002, DXMT beside wined3d) | passed | exit 0 | exit 0 (DXMT copied in by the script) | Not watched | New fixtures: audio-tone passed, controller-input passed with no controller attached, window-modes passed (150 display modes). Before the script copied DXMT in, d3d11-triangle gave exit 13, as expected with wined3d |
| 2026-10-14 | own-wine-11.0-patches-0001-0003-clean | wine-11.0 | Clean rebuild with patches 0001 to 0003 and DXMT | passed | exit 0 | exit 0 | Not watched | All seven fixtures pass; patch 0003 changes nothing for them |
