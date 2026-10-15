# ADR 0013: Vulkan through MoltenVK in our Wine build

* **Status:** Accepted
* **Date:** 2026 10 15
* **Deciders:** maintainer (buricodes), approved adding MoltenVK on 2026-10-15
* **Related requirements:** FR-RT-01, PRD section 3 (recent games), `docs/UNSUPPORTED.md`

## Context

Our Wine build was configured `--without-vulkan`, so Windows programs that use Vulkan could not run. Red Dead Redemption 2 offers only Vulkan or Direct3D 12, and Vulkan is also what later translation layers (DXVK, vkd3d) build on. macOS has no Vulkan driver. The maintainer wants Susi to run any game it technically can, starting with big titles.

## Options considered

1. **MoltenVK**, Khronos' Vulkan implementation on Metal (Apache 2.0). WineHQ's and CrossOver's macOS builds use it. Official releases ship a universal `libMoltenVK.dylib`.
2. **KosmicKrisp** or other newer Vulkan on Metal drivers. Less mature and not what Wine's macOS builds are tested with.
3. **No Vulkan.** Leaves Vulkan games and every Vulkan based layer out.

## Decision

Option 1. `Spikes/wine-build/build-wine.sh` downloads the official MoltenVK 1.4.2 macOS release (SHA 256 pinned), keeps its Intel part, places it beside Wine's other libraries and configures Wine `--with-vulkan`; Wine loads it as `@rpath/libMoltenVK.dylib`. The Khronos Vulkan headers (Homebrew `vulkan-headers`, build only) compile a new test program, `vulkan-clear`.

## Consequences

* Checked on 2026-10-15 with the new runtime `~/Wine/wine-11.0-vulkan`: `vulkan-clear` found the Apple M5 through MoltenVK 1.4.2 (Vulkan 1.4) and presented 756 frames in 10 seconds; all other test programs passed (Direct3D 11 on DXMT, sound, windows); `RealLaunchTests`, `RealInstallTests` and `RealSteamTests` passed.
* MoltenVK is not a complete Vulkan: some features games use are missing or emulated (geometry shaders, some descriptor and memory features). Each Vulkan game needs its own test; RDR 2 is not proven by this.
* MoltenVK is Apache 2.0; if the runtime is ever shipped, its notice goes with it (`THIRD_PARTY.md`).
* MoltenVK updates are pinned by hash and changed deliberately, like the other build inputs.
* Next on this path: a free Vulkan game for a real test, then Direct3D 12 with the user's own D3DMetal (never shipped by us, ADR 0003), then the Rockstar Games Launcher.
