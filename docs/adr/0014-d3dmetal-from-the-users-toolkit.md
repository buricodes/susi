# ADR 0014: Direct3D 12 through the user's own D3DMetal on a CrossOver source runtime

* **Status:** Accepted, to be reviewed by the maintainer
* **Date:** 2026 10 15
* **Deciders:** maintainer (buricodes), who asked for Direct3D 12 games ("whatever you prefer" for the route) and downloaded Apple's toolkit; details chosen from tests on the maintainer's Mac
* **Related requirements:** FR-RT-01, ADR 0003, ADR 0005, ADR 0013, `docs/UNSUPPORTED.md`

## Context

Recent games the maintainer wants (Black Myth: Wukong, Ghost of Tsushima, Red Dead Redemption 2) use Direct3D 12. Wine's own Direct3D 12 (vkd3d) on MoltenVK passes a small test but the Wukong benchmark never showed a window with it. Apple's D3DMetal, part of the Game Porting Toolkit, is what CrossOver uses for such games. Its licence lets the user install and use it on Apple hardware to develop, test or evaluate games; Susi never ships it (ADR 0003).

Tests on 2026-10-15 (`docs/GAME_TESTS.md`) found:

* D3DMetal 3.0 works on our build of CodeWeavers' CrossOver 26.3 source (Wine 11.0) when its libraries are found before Wine's own; D3DMetal 4.0 beta 3 does not (crash at start), and neither works with standard Wine 11.
* Steam's window works beside D3DMetal 3.0 on that runtime (with Wine's own Direct3D on its OpenGL renderer), but not beside 4.0 beta 3, and Apple's NVIDIA imitation (`nvapi64`) crashes Steam's web helper.
* Steam does not show a window on Apple's own toolkit Wine 7.7.

## Options considered

1. **Copy D3DMetal into the runtime.** Simple, but changes a runtime with someone else's files and ties the runtime to one user's toolkit.
2. **A folder searched before Wine's own (`WINEDLLPATH_PREPEND`)**, as Gcenx's open source recipe for the toolkit Wine does, pointing at a copy of the user's D3DMetal in Susi's support folder. Needs a small Wine patch.
3. **Wait for a D3DMetal that fits standard Wine.** No sign of one.

## Decision

Option 2.

* Patch 0004 adds `WINEDLLPATH_PREPEND` to Wine's library search (standard and CrossOver source builds).
* `build-wine.sh … crossover` builds the CrossOver source runtime and marks it with `share/susi/crossover`.
* Settings has "Import from Game Porting Toolkit…": the user chooses Apple's "Evaluation environment for Windows games" disk image. Susi mounts it read only, checks that `D3DMetal.framework` satisfies `anchor apple and identifier "com.apple.D3DMetal"`, and copies `D3DMetal.framework`, `libd3dshared.dylib`, the `d3d10`, `d3d11`, `d3d12` and `dxgi` libraries (the Unix side ones are links to `libd3dshared.dylib`) and the licence into `~/Library/Application Support/dev.susi.app/D3DMetal`. The NVIDIA and AMD imitations are left out.
* On a marked runtime, every Wine command sets `WINEMSYNC=1` (added 2026-10-16 after the Wukong benchmark froze with low CPU use; `d3d12-clear` runs on D3DMetal with it), launches set `WINE_D3D_CONFIG=renderer=gl`, and, when D3DMetal is imported, `WINEDLLPATH_PREPEND` to that folder. A new graphics choice, "D3DMetal (DirectX 12)", uses Wine's builtin slots (which then resolve to D3DMetal) for `d3d11`, `dxgi` and `d3d10core`; DXMT stays the default for games.

## Consequences

* The user must download the toolkit from Apple with their own Apple ID; version 3.0 is the one known to work.
* With D3DMetal imported, the "Wine's own" choice on that runtime also reached D3DMetal's `d3d11` and `dxgi`, because they came first. In the throwaway test Steam's programs survived that, but the maintainer's signed in Steam hung in its compositor (2026-10-16); with `steam.exe` and `steamwebhelper.exe` on DXMT it worked. So on such a runtime Steam's programs must use DXMT. Since 2026-10-16 this is automatic: D3DMetal's folder is put first only for launches whose settings use D3DMetal, and in those launches programs set to Wine's own get DXMT. Since 2026-10-17 Steam itself starts without D3DMetal unless Play in Susi starts a game set to D3DMetal, restarting Steam when the mode must change, because the Rockstar Games Launcher crashes on DXMT and must keep Wine's own. Checking DXMT for Steam on the standard runtime is still a follow up.
* Direct3D 12 games need "D3DMetal (DirectX 12)" set for their program; for Steam games that is a per program setting on the Steam entry for now. Choosing it automatically is a follow up.
* A runtime without patch 0004 ignores the setting and quietly uses Wine's own Direct3D 12; the runtime detail screen only checks the CrossOver marker.
* Proven with a real Direct3D 12 game on 2026-10-16: the Wukong benchmark ran with "DX12 On" at 80 FPS average, with frame generation off (with it on, D3DMetal faults and Wine freezes; `docs/GAME_TESTS.md`).
