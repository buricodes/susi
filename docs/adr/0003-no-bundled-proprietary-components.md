# ADR 0003: No bundled proprietary components without confirmed rights

* **Status:** Accepted
* **Date:** 2026 10 12
* **Related requirements:** PRD sections 13 and 14 (OQ-05), docs/LICENSING.md

## Context

Some useful components (notably Apple's D3DMetal) are distributed under proprietary terms. Bundling them without permission would create legal risk for the project and its users.

## Decision

Proprietary components are never committed or shipped unless a written licence permits it. They may be supported as optional, user installed components if their terms allow that use. The app detects them; it does not download or extract them from Apple's packages on the user's behalf unless the terms clearly permit it.

## Consequences

Some setups need an extra manual step by the user. The project remains clean to distribute.
