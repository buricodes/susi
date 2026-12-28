# Security

This document has two parts: the public **security policy** (how to report vulnerabilities) and the **engineering security requirements and threat model** that every contributor, human or AI, must follow.

---

## Part 1: Security policy

### Supported versions

Until the first release candidate, only the latest commit on `main` is supported. After release, the latest minor version receives security fixes.

### Reporting a vulnerability

Please do **not** open a public issue for security problems.

Report privately through GitHub's private vulnerability reporting ("Report a vulnerability" under the Security tab). Include:

* A description of the issue and its impact.
* Steps to reproduce, or a proof of concept.
* Affected version or commit.
* Your macOS version and Mac model.

We aim to acknowledge reports within 5 working days and to agree a disclosure timeline with you. We credit reporters unless they ask us not to.

### Scope

In scope: the application, its runtime download and update mechanism, profile handling, diagnostics export and build scripts.

Out of scope: vulnerabilities in Wine, graphics translation layers, Steam or games themselves (please report those upstream; we are happy to help coordinate), and issues requiring an already compromised user account.

---

## Part 2: Security requirements and threat model

### 2.1 The most important fact

**Wine is not a sandbox.** A Windows program running under Wine runs as the current macOS user, with that user's file access, network access and privileges. A malicious Windows installer can read the user's documents, SSH keys and browser data just as a malicious Mac app could.

Consequences:

* We must never imply that running something "inside Wine" makes it safe.
* The UI must make clear that users should only run installers and games from sources they trust.
* Our own app must not add privileges or weaken macOS protections on top of this.

### 2.2 Assets we protect

| Asset | Why it matters |
|---|---|
| User credentials (Steam and others) | Account takeover |
| Session tokens and cookies inside prefixes | Account takeover |
| User files outside game folders | Privacy and integrity |
| Integrity of runtimes we download | Supply chain compromise affects every user |
| Integrity of profiles we ship | A malicious profile could run arbitrary commands |
| The update channel | Compromise reaches every installation |
| Diagnostic bundles | Can leak usernames, paths, tokens |
| Signing keys | Ability to ship malicious builds as us |

### 2.3 Threat actors

* A malicious or compromised profile author (community submissions).
* A malicious Windows installer obtained by the user.
* An attacker tampering with runtime downloads or updates (network or hosting compromise).
* A compromised dependency or build tool.
* Accidental leakage by our own logging or diagnostics.

### 2.4 Threats and controls

| ID | Threat | Controls |
|---|---|---|
| T1 | Profile executes arbitrary commands | Profiles are declarative data validated against a strict JSON Schema. No shell fields, no scripts, no pre or post launch hooks in the schema. Unknown fields are rejected. Environment variables and DLL overrides come from allowlists. |
| T2 | Path traversal from profile or installer paths | All paths are resolved, standardised and checked to be inside the expected prefix or game root. Reject `..` segments, absolute paths where relative are required, and symlinks that escape the root. |
| T3 | Command injection when launching | Use `Process` with `executableURL` and an argument array only. Never invoke `/bin/sh`, `bash -c`, `osascript` or `system()` with user or profile data. |
| T4 | Tampered runtime download | Downloads come only from URLs in a pinned manifest. Each artefact has a SHA 256 checksum; the manifest itself is signed (for example with an Ed25519 key). Verify before extraction. Extract to a temporary directory, verify again, then move atomically. HTTPS only. |
| T5 | Tampered app update | Each update is described by a file signed with the maintainer's Ed25519 key, which the app checks before it downloads anything (ADR 0038). The app then checks the fingerprint, code signature, identifier and version. During the alpha, updates have no Developer ID signature or notarisation, by the maintainer's decision; they come later. |
| T6 | Credential and token leakage in logs | Every log line passes through `Redactor`. Redaction covers Steam tokens and session identifiers, `Authorization` headers, email addresses, the user's home path (replaced with `~`), the macOS username and any value of known sensitive environment variables. Never log the contents of Steam config files. |
| T7 | Diagnostic bundle leaks personal data | Bundles contain an allowlisted set of files only, redacted, and are shown to the user for review before saving. Report a Problem and Ask AI fill in a GitHub form, an email or an AI prompt with redacted facts and log lines the user can read first; only the user can send it (ADR 0039). Nothing is uploaded automatically. |
| T8 | Privilege escalation | The app never requests administrator privileges, never installs privileged helpers, never uses `sudo` and never asks users to disable SIP, Gatekeeper or library validation. |
| T9 | Weakening Gatekeeper | Do not remove quarantine attributes from arbitrary files. If a runtime we have verified needs quarantine removed, remove it only from that verified runtime directory, and record it. Never on user supplied installers or games without explicit, informed consent. |
| T10 | Malicious dependency | Every dependency is pinned (`Package.resolved` committed), reviewed, listed in `THIRD_PARTY.md` and approved in review. Prefer few dependencies. Enable Dependabot or equivalent alerts. |
| T11 | Signing key compromise | Signing keys never live in the repository. CI uses protected secrets with restricted access. Release signing requires maintainer approval. |
| T12 | Cross game contamination | Separate prefix per game by default; profile writes are scoped to that game's directories. |
| T13 | Corrupted state after crash | Atomic writes (write to temporary file, then rename). Versioned formats with migrations and backups. |
| T14 | Untrusted content in UI | Treat game names and metadata from profiles or stores as untrusted text. No rendering of HTML or Markdown from profiles without sanitising. |

### 2.5 macOS platform security

* **Code signing and notarisation:** release builds are signed with a Developer ID certificate, built with the Hardened Runtime, and notarised.
* **Entitlements:** request the minimum. Each entitlement is justified in `docs/adr/`. Expect that the App Sandbox is incompatible with launching Wine processes; if so, record this decision in an ADR rather than silently omitting it.
* **Hardened Runtime exceptions:** only add exceptions (such as `com.apple.security.cs.disable-library-validation`) if Phase 0 proves they are required, and document why.
* **Rosetta 2:** detect and prompt the user to install it through Apple's own mechanism. Do not install it silently.
* **Keychain:** if the app ever stores secrets of its own (it should not need to for the MVP), use the Keychain, never plain files or `UserDefaults`.

### 2.6 Data handling and privacy

* Core functionality works offline.
* No telemetry in the MVP. Any future telemetry is opt in, documented and anonymous.
* No analytics SDKs.
* Diagnostic uploads only by explicit user action.
* Store app data under `~/Library/Application Support/<bundle id>/` with user only permissions.

### 2.7 Legal safety rules (enforced as security rules)

* No code to bypass DRM, anti cheat, licence or ownership checks.
* No automated Steam login, credential capture or scraping of Steam session data.
* No proprietary binaries in the repository or release artefacts without confirmed redistribution rights.

### 2.8 Secure development checklist (every pull request)

* [ ] No new `Process` call built from strings or through a shell.
* [ ] All new file paths validated against their expected root.
* [ ] All new logging goes through `Redactor`.
* [ ] No new dependency without `THIRD_PARTY.md` entry and approval.
* [ ] No new entitlement without an ADR.
* [ ] Profile schema changes reviewed for new execution surfaces.
* [ ] Downloads verified by checksum and signature.
* [ ] Tests added for validation and redaction logic touched.

### 2.9 Security testing

* Unit tests for profile validation with malicious samples (path traversal, unknown fields, oversized values, injection strings).
* Unit tests for `Redactor` with real world shaped log samples (synthetic data only, never real tokens).
* Tests that a failed checksum or signature aborts installation and leaves no partial files.
* Periodic review of entitlements and Hardened Runtime exceptions.
* A security review before the release candidate (Phase 5).
