# ADR 0005: First runtime route: our own Wine build with a small patch set

* **Status:** Accepted
* **Date:** 2026 10 12
* **Deciders:** maintainer (accepted the recommendations on 2026 10 12)
* **Related requirements:** FR-RT-01 to FR-RT-06, OQ-03, ADR 0002, ADR 0003

## Context

Phase 0 tested several ways of getting a Wine runtime on Apple Silicon (`docs/FEASIBILITY.md` section 3):

* The WineHQ macOS build (Wine 11.0) runs console and GUI programs reproducibly, but cannot give Direct3D 11 by itself, and DXMT cannot attach to it because its Mac driver hides the functions DXMT needs.
* No current, self contained, prebuilt CrossOver based Wine exists: Gcenx no longer publishes one and Sikarugir's engines need Sikarugir's wrapper.
* Wine 11.0 built from WineHQ source with one small patch (`Spikes/wine-build/patches/0001-*`) plus DXMT v0.80 passes all three fixtures, including the Direct3D 11 triangle, seen by the maintainer twice, and rebuilds reproducibly in 8 minutes.
* WineHQ builds are not signed or notarised, and Homebrew disabled them for failing Gatekeeper checks. Any runtime we hand to users must be signed and notarised by us.

ADR 0002 says forking upstream components needs its own ADR with a technical reason. Carrying a patch on Wine is a small fork.

## Options considered

1. **WineHQ prebuilt builds.** No build work. No Direct3D 11 path, unsigned, and we cannot change them.
2. **Wine built from CrossOver's published source.** Exports what DXMT needs without patches. Based on an older Wine, larger to build, and we would follow CodeWeavers' release timing.
3. **Third party engines (Sikarugir).** Not self contained; depend on another project's packaging.
4. **Our own build of upstream Wine with a small, documented patch set.** Current Wine, Direct3D 11 through DXMT proven, reproducible, and something we can sign. Costs: we own a build pipeline and must keep the patch working.

## Decision

Option 4. The first runtime is Wine built by us from WineHQ source, currently 11.0, with the smallest possible patch set, kept in the repository with a reproducible build script.

Technical reason for the patch (ADR 0002): without it, no Direct3D 11 route open to us works on this hardware.

Patch rules: each patch is small, has a stated reason in the build README, and is offered upstream to Wine or DXMT. The goal is zero patches.

## Consequences

* Easier: one runtime we fully understand, can rebuild from scratch and can sign.
* Harder: we maintain build scripts and update them for each Wine release.
* Follow up before Phase 1 runtime work:
  * Fix the known leak in patch 0001 (client surface never released).
  * Add GnuTLS (Steam and HTTPS need it), Vulkan and other missing optional libraries to the build.
  * Move the build from `Spikes/` to `Scripts/` with tests, then into CI.
  * Plan signing and notarisation (FR-RT-06).
  * Offer patch 0001 upstream.
* Revisit if: Wine or DXMT makes the patch unnecessary; Rosetta 2's reduction in macOS 28 (2027) forces a native ARM64 Wine; or maintaining the build costs more than adopting CrossOver's source.
