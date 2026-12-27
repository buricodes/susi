# ADR 0032: Wine without Rosetta before macOS 28

* **Status:** Proposed
* **Date:** 2026 12 24
* **Deciders:** maintainer (buricodes)
* **Related requirements:** ADR 0005, ADR 0006, ADR 0014, ADR 0025

## Context

Every runtime Susi uses is Intel code and needs Rosetta. Apple says Rosetta is available "using macOS 27 or earlier", and that from macOS 28 it is only for "certain older, unmaintained games" (https://support.apple.com/en-us/102527, read 2026-12-24).

Wine 11.23 (27 November 2026) added a native macOS build for Apple chips, reported to need macOS 27 (https://www.iclarified.com/103935/wine-1123-adds-native-apple-silicon-support-on-macos). Wine's own announcement was not read.

The source of Wine 12.0-rc3 (commit `8233e7e`) shows what is missing: `dlls/xtajit64/cpu.c`, the part that runs 64 bit Intel programs on Arm, only logs "x64 emulation not implemented". A native Wine therefore needs a separate translator before it can run ordinary Intel games and apps.

## Options considered

1. **Stay on Rosetta** and tell users not to move to macOS 28.
2. **Native Wine with a separate translator**, such as FEX, supplied as Wine's `xtajit64`. Whether FEX works this way on macOS is not known to us.
3. **Wait for the source our runtime is built from** to include a complete native route.

## Proposal

Keep the current runtimes for macOS 27 and earlier, and follow options 2 and 3. Start with a spike once a Mac with macOS 27 is available. It should answer, in this order: does a native build start, does an Arm program run, which translator runs an Intel program, and do DXMT and D3DMetal work with it.

## Consequences

* Nothing changes in Susi now, and none of this has been built or run.
* A translator would be a new dependency, so it needs the maintainer's approval and a licence check.
