# ADR 0007: Project licence

* **Status:** Accepted
* **Date:** 2026 10 12
* **Deciders:** maintainer (accepted the recommendations on 2026 10 12)
* **Related requirements:** OQ-02, `docs/LICENSING.md` section 4

## Context

* Components we would ship are LGPL (Wine, vkd3d, DXMT after v0.80), MIT (DXMT v0.80, Sparkle), Apache 2.0 (MoltenVK), zlib (DXVK) and the FreeType Licence (`docs/FEASIBILITY.md` section 6).
* Wine and DXMT run as separate, replaceable libraries and programs. Our Swift code does not link to them.
* Similar projects: Whisky, Mythic and Heroic use GPL 3.0; CrossOver is proprietary.
* This is engineering guidance, not legal advice.

## Options considered

1. **MIT.** Shortest and best known. No patent grant.
2. **Apache 2.0.** Permissive like MIT, adds an explicit patent grant and clear contribution terms. Compatible with GPL 3.0, but not with GPL 2.0 only code, which we do not use.
3. **MPL 2.0.** Changes to our own files must stay open, while other code can use ours freely.
4. **GPL 3.0.** All derived apps must stay open source. Matches Whisky and Mythic. Discourages closed source copies.

## Decision

**Apache 2.0**. It lets anyone learn from and reuse the code, protects contributors with a patent grant, works with every component we plan to ship, and suits a project meant to be showcased and contributed to.

GPL 3.0 was the alternative, if keeping every derivative open source had mattered more than the widest reuse.

The maintainer accepted Apache 2.0 on 2026 10 12; `LICENSE` and `NOTICE` were added the same day.

## Consequences

* Apache 2.0: a `LICENSE` and `NOTICE` file; contributions accepted under the same licence.
* Either way: shipped LGPL components need their source, our patches and build scripts published for each release; all third party notices ship with the app.
* Revisit if we ever need to include GPL code directly in the app.
