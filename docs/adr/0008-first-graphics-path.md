# ADR 0008: First graphics path: DXMT for Direct3D 10 and 11

* **Status:** Accepted
* **Date:** 2026 10 12
* **Deciders:** maintainer (accepted the recommendations on 2026 10 12)
* **Related requirements:** PRD graphics requirements, ADR 0003, ADR 0005

## Context

Phase 0 results (`docs/FEASIBILITY.md` sections 3 and 5):

* Wine's own wined3d cannot reach Direct3D 11 feature level 11_0 on macOS, through either OpenGL (stuck at OpenGL 4.1) or Vulkan on MoltenVK (no geometry shaders or pipeline statistics queries).
* DXMT (Direct3D 10 and 11 to Metal) reaches feature level 11_0, and with our Wine build it draws the test triangle. CrossOver ships it.
* Apple's D3DMetal covers Direct3D 11 and 12 but cannot be redistributed (ADR 0003).
* DXVK on macOS is frozen at 1.10.3 (2023) and limited by MoltenVK.
* Direct3D 12 on macOS without D3DMetal has no proven open route yet.

## Options considered

1. **DXMT.** Open source, active, Metal native, proven on our hardware. Young project (v0.80), licence moving to LGPL.
2. **D3DMetal.** Best coverage, including Direct3D 12. Cannot be shipped; user must install it; licence unclear.
3. **DXVK with MoltenVK.** Open and redistributable, but stale and feature limited.

## Decision

For the first gaming milestone:

* **Direct3D 10 and 11:** DXMT, the default.
* **Direct3D 9 and older:** Wine's built in wined3d, to be tested in Phase 2.
* **Direct3D 12:** out of scope for the first milestone.
* **D3DMetal:** may be supported later only as an optional, user installed backend (ADR 0003), after its licence terms are understood.
* **DXVK:** not pursued.

The choice is per profile through the `graphics.backend` field (`docs/PROFILE_SCHEMA.md`), so games can use a different backend when evidence supports it. The schema's example values (`wined3d`, `d3dmetal`, `dxvk`) do not yet include `dxmt`.

## Consequences

* The first gaming milestone targets Direct3D 9 to 11 games.
* We track DXMT releases and its LGPL change; pinning to v0.80 (MIT) is only short term.
* Follow up: add `dxmt` to the `graphics.backend` values when the schema is implemented in Phase 1 (a schema change, so it needs maintainer approval); test candidate games across Direct3D versions in Phase 2; add a Direct3D 9 fixture.
* Revisit if DXMT stalls, if Apple clarifies D3DMetal redistribution, or if an open Direct3D 12 route appears.
