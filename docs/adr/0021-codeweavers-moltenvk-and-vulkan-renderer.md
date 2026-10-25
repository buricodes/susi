# ADR 0021: CodeWeavers' MoltenVK and Wine's Vulkan renderer on CrossOver based runtimes

* **Status:** Accepted, to be reviewed by the maintainer
* **Date:** 2026 10 25
* **Deciders:** maintainer (buricodes), who approved the switch and a runtime rebuild after playing Red Dead Redemption 2 in Susi ("u can do whatever u want just keep making progress")
* **Related requirements:** FR-RT-01, ADR 0008, ADR 0013, ADR 0014, ADR 0020, `docs/GAME_TESTS.md`

## Context

The Rockstar Games Launcher needs Wine's own Direct3D (it fails on DXMT and D3DMetal). On the CrossOver based runtime, Susi sent Wine's own Direct3D to its OpenGL renderer (`WINE_D3D_CONFIG=renderer=gl`), because its Vulkan renderer failed with Khronos' MoltenVK 1.4.2, which lacks geometry shaders, so Wine cannot reach Direct3D 10 or 11 on it. CrossOver ships CodeWeavers' fork of MoltenVK 1.2.10, published in its source archive, which reports geometry shaders. On 2026-10-25 the launcher on Wine's Vulkan renderer with that MoltenVK, Social Club with D3DMetal and its GPU work in process (patch 0003), and the game on D3DMetal Direct3D 12 let Red Dead Redemption 2 start and play in Susi.

## Options considered

1. **Keep Khronos' MoltenVK and the OpenGL renderer.** The Rockstar sign in stayed invisible in every try.
2. **Build CodeWeavers' MoltenVK from the CrossOver source already pinned for the CrossOver based runtime, and keep Wine's Vulkan renderer there (as CrossOver does).** Older MoltenVK base (1.2.10 against 1.4.2), built with Xcode, fetching MoltenVK's own pinned dependency revisions.
3. **Choose the renderer per program.** Needs a new profile field (a schema change) and still needs geometry shaders for the Vulkan renderer.

## Decision

Option 2.

* `build-wine.sh … crossover` builds `sources/moltenvk` of the pinned CrossOver archive with its own `External/SPIRV-Cross`; `fetchDependencies` gets the other dependencies at the commits named in its `ExternalRevisions`. The WineHQ build keeps Khronos' release.
* Such runtimes are marked `share/susi/vulkan-renderer`; Susi then leaves `WINE_D3D_CONFIG` unset, so Wine's own Direct3D uses its Vulkan renderer.
* Patch 0003 also adds `--in-process-gpu` to `SocialClubHelper.exe`, like Steam's web helper, because Social Club draws off screen and its separate GPU process shows nothing under Wine.

## Consequences

* The Rockstar launcher's sign in works on the rebuilt runtime; games and launchers on Wine's own Direct3D now use Vulkan on that runtime and need retesting (`make real-tests`).
* CodeWeavers' MoltenVK lags Khronos' releases; Susi follows CrossOver source releases for it. Licence is Apache 2.0 like Khronos' (`THIRD_PARTY.md`).
* The runtime is rebuilt and repacked under a new name, `wine-cx26.3-r2`; the old one stays until the new one is tested.
* Revisit when Khronos' MoltenVK gains geometry shaders, or if a per program renderer is needed.
