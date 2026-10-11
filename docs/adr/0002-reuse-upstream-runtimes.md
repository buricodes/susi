# ADR 0002: Manage existing runtimes rather than build our own

* **Status:** Accepted
* **Date:** 2026 10 12
* **Related requirements:** FR-RT-01, PRD section 13

## Context

Windows compatibility and graphics translation are enormous engineering efforts already underway in Wine and related projects.

## Decision

The app is a management layer. It integrates existing runtimes through replaceable adapters (`CompatibilityRuntime` protocol). Forking upstream components requires a separate ADR with a documented technical reason.

## Consequences

We depend on upstream release cycles and bugs. We contribute fixes upstream. The adapter boundary lets us switch or add runtimes as Phase 0 and later evidence dictates.
