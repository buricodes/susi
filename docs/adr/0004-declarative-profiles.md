# ADR 0004: Game profiles are declarative data

* **Status:** Accepted
* **Date:** 2026 10 12
* **Related requirements:** FR-PRF-04, FR-PRF-05, SECURITY.md T1 to T3

## Context

Community profiles are a core feature and also the largest attack surface: a profile that can run commands can compromise users.

## Decision

Profiles are JSON validated against a strict schema with allowlists. They cannot contain commands, scripts, hooks or executable URLs. Any new capability is added as a typed, validated field after security review.

## Consequences

Some exotic workarounds cannot be expressed until a safe field is designed for them. This is acceptable: safety outweighs breadth.
