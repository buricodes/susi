# ADR 0010: No App Sandbox

* **Status:** Accepted
* **Date:** 2026 10 12
* **Deciders:** maintainer (accepted 2026 10 12)
* **Related requirements:** `SECURITY.md` section 2.5, FR-LCH-01, FR-INS-01

## Context

`SECURITY.md` expects the App Sandbox to be incompatible with launching Wine processes and asks for that decision to be recorded rather than silently omitted. The app must:

* run Wine, an unsandboxed program built separately, which starts many child processes;
* read and run game files anywhere the user keeps them, including folders chosen long ago;
* create prefixes with tens of thousands of files under Application Support.

A sandboxed app's child processes inherit its sandbox; Wine cannot work inside it.

## Options considered

1. **App Sandbox with a helper.** A sandboxed interface talking to an unsandboxed helper. Large effort, and the helper is as powerful as an unsandboxed app.
2. **No App Sandbox, Hardened Runtime on.** Same model as CrossOver and other Wine frontends. Protection comes from our own rules: validated profiles, argument array processes, allowlists, redaction, path checks.

## Decision

Option 2. The app is not sandboxed. Release builds (Phase 4) use the Hardened Runtime with no extra entitlements unless a later ADR justifies one.

## Consequences

* The app cannot be distributed through the Mac App Store.
* Our own safeguards carry the security load; `SECURITY.md` section 2.8 applies to every change.
* Revisit if Apple offers a sandbox exception that allows running Wine safely.
