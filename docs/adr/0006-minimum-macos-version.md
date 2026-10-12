# ADR 0006: Minimum macOS version: macOS 15 Sequoia on Apple Silicon

* **Status:** Accepted
* **Date:** 2026 10 12
* **Deciders:** maintainer (accepted the recommendations on 2026 10 12)
* **Related requirements:** OQ-04, NFR compatibility requirements in `docs/PRD.md`

## Context

* All Phase 0 testing so far ran on one Mac: M5, macOS 26.5.1 (`docs/FEASIBILITY.md` section 1).
* Our Wine build targets macOS 14, following WineHQ's own macOS package recipe.
* DXMT v0.71 release notes say macOS 14 Sonoma misrenders and recommend macOS 15 Sequoia or later.
* CrossOver 27 requires macOS 14 or later; the active Whisky fork requires macOS 15 or later.
* Supporting older systems multiplies testing work, and we have no older test machine yet.

## Options considered

1. **macOS 14 Sonoma.** Widest reach. Known DXMT rendering problems; untested by us.
2. **macOS 15 Sequoia.** Avoids the known DXMT issue; matches the most similar active open source project. Excludes Sonoma users.
3. **macOS 26 only.** Matches our only test machine. Excludes many users for no proven reason.

## Decision

Option 2: macOS 15 Sequoia or later, Apple Silicon only. Intel Macs are out of scope.

This is provisional until tested on a macOS 15 machine. The Wine build keeps its macOS 14 deployment target, so lowering the minimum later needs testing, not rebuilding.

## Consequences

* The app can use SwiftUI and system APIs available in macOS 15.
* Sonoma users are excluded unless evidence later shows it works well.
* Follow up: run the fixtures on a macOS 15 Mac and, if possible, an M1, and record results in `docs/FEASIBILITY.md`.
* Revisit if testing shows macOS 14 works well with DXMT, or if Apple's Rosetta 2 changes force a later minimum.
