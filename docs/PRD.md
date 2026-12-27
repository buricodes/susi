# Product Requirements Document

**Project:** Open Source Windows Gaming Compatibility Platform for macOS
**Working title:** TBD
**Version:** 1.2 (structured for implementation)
**Status:** Approved for Phase 0
**Target platform:** Apple Silicon Macs
**Business model:** Open source; future monetisation undecided

Requirement IDs (for example `FR-LCH-03`) are stable. Reference them in issues, commits, tests and pull requests so that every piece of work traces back to a requirement.

---

## 1. Overview

### 1.1 Product

An open source, native macOS application that makes it easier to install, configure, launch and manage Windows games, and since version 1.2 ordinary Windows apps, on Apple Silicon Macs. It combines existing compatibility technology with a purpose built interface and game management system, inspired by products such as CodeWeavers CrossOver.

The product prioritises accessibility, ease of use, reproducibility and transparency. Users should not need to understand Wine configuration, graphics translation, Windows prefixes or runtime dependencies to attempt to play a supported game.

### 1.2 Problem

Many Windows games have no native macOS version. Even where a compatibility route exists, getting a game working can mean finding a compatible runtime, configuring a Windows environment, choosing graphics translation components, installing dependencies and DLLs, troubleshooting launch failures, applying game specific workarounds and maintaining all of this after updates.

Steam adds further complexity. Users may already own Windows games on Steam but have no reliable way to know whether those games will run on their Mac or how to configure them.

### 1.3 Solution

A unified application providing a central game library, guided installation, integration with an existing compatibility runtime, per game isolated environments, Steam workflows for games the user owns, verified configurations, diagnostics with understandable errors, and a foundation for community contributions.

It supports games that can be supported reliably rather than claiming universal compatibility.

### 1.4 Core principle

**Make existing compatibility technology easier to use, make supported games easier to run, and make every compatibility claim reproducible.**

---

## 2. Vision

Turn a complicated compatibility workflow into a straightforward, transparent, community driven experience, where users discover supported games, install or import them, launch with minimal configuration, and benefit from improvements contributed by others, without duplicating engineering already done upstream.

---

## 3. Goals

### 3.1 Primary goals

| ID | Goal | Measure of success |
|---|---|---|
| G1 | Simplify Windows game setup | A non technical tester sets up a verified game using only the UI |
| G2 | Unified library | All supported games viewed, configured and launched from one native app |
| G3 | Support Steam owned games | Validated Steam workflow per section 7 |
| G4 | Automate configuration | Tested profile selected automatically for game, runtime and host |
| G5 | Understandable failures | Every detectable failure produces a categorised, plain English message |
| G6 | Sustainable open source project | Reproducible build, documented setup, external contributors able to land changes |

### 3.2 Secondary goals

Additional stores and installation methods; evidence based performance tuning; a community compatibility database; runtime updates with safe rollback; accessibility, localisation and native polish; optional automated diagnostics and AI assisted troubleshooting.

---

## 4. Users

### 4.1 Primary: the Mac gamer

Owns Windows games (often on Steam), prefers a graphical interface to the terminal, wants simple install and launch, and needs honest compatibility information before investing time.

### 4.2 Secondary: the technically curious Mac user

Comfortable experimenting, but wants organisation, reproducible configurations and simpler management. Expects access to advanced settings.

### 4.3 Secondary: the open source contributor

Wants to improve compatibility, macOS integration, runtime management, documentation or testing. Needs clear architecture, contribution rules and reproducible tests.

### 4.4 User stories

| ID | Story |
|---|---|
| US-01 | As a Mac gamer, I want to see whether a game is known to work on my Mac before I install it, so that I do not waste time. |
| US-02 | As a Mac gamer, I want to add a game I have installed and launch it with one click. |
| US-03 | As a Mac gamer, I want to run a Windows installer I legally own through a guided flow. |
| US-04 | As a Mac gamer, I want to sign in to Steam through Steam itself and play supported games I own. |
| US-05 | As a Mac gamer, when a game fails, I want to know whether it is a known limitation or a fixable configuration problem. |
| US-06 | As a curious user, I want to change launch arguments and runtime per game without affecting other games. |
| US-07 | As a curious user, I want to back up and restore a game's environment before experimenting. |
| US-08 | As a contributor, I want to submit a compatibility report with exact versions and reproduction steps. |
| US-09 | As a contributor, I want to build the app from source by following documented steps. |
| US-10 | As any user, I want to export diagnostics without leaking my credentials or personal data. |

---

## 5. Functional requirements

Priority: **M** = MVP must have, **P2** = first gaming MVP, **P3** = Steam phase, **L** = later.

### 5.1 Application shell (FR-APP)

| ID | Requirement | Priority |
|---|---|---|
| FR-APP-01 | Launches as a standard, signed macOS app on supported Apple Silicon Macs. | M |
| FR-APP-02 | Shows a game library with each game's name, status and primary action. | M |
| FR-APP-03 | Shows installation, launching, running, failed and stopped states clearly. | M |
| FR-APP-04 | Persists user preferences across restarts. | M |
| FR-APP-05 | Provides Library, Add Game, Game Details, Runtime Manager, Diagnostics and Settings screens. | M (basic), P2 (complete) |
| FR-APP-06 | Never blocks the main thread during installs, launches or downloads. | M |

### 5.2 Runtime management (FR-RT)

| ID | Requirement | Priority |
|---|---|---|
| FR-RT-01 | Integrates at least one existing compatibility runtime through a replaceable adapter. | M |
| FR-RT-02 | Detects whether the runtime is installed and usable, including Rosetta 2 availability. | M |
| FR-RT-03 | Reports runtime version, architecture and basic host information. | M |
| FR-RT-04 | Produces a clear, categorised error when runtime initialisation fails. | M |
| FR-RT-05 | Supports multiple runtime versions side by side. | P2 |
| FR-RT-06 | Downloads runtimes only from pinned sources with verified checksums and signatures. | P2 |
| FR-RT-07 | Supports runtime updates with rollback to the previous version. | L |

### 5.3 Prefix management (FR-PFX)

| ID | Requirement | Priority |
|---|---|---|
| FR-PFX-01 | Creates an isolated Windows prefix per game by default. | M |
| FR-PFX-02 | Records which runtime version created and last used each prefix. | M |
| FR-PFX-03 | Prevents configuration changes in one prefix affecting another. | M |
| FR-PFX-04 | Backs up and restores a prefix's configuration. | P2 |
| FR-PFX-05 | Warns before destructive operations such as deleting or resetting a prefix. | M |
| FR-PFX-06 | Allows a shared prefix where required (for example a Steam client prefix). | P3 |

### 5.4 Game profiles (FR-PRF)

| ID | Requirement | Priority |
|---|---|---|
| FR-PRF-01 | Stores game name, executable location, runtime and configuration. | M |
| FR-PRF-02 | Allows editing of basic launch settings (arguments, runtime, selected options). | M |
| FR-PRF-03 | Keeps each game's configuration separate. | M |
| FR-PRF-04 | Uses a versioned schema, validated before use (see `PROFILE_SCHEMA.md`). | M |
| FR-PRF-05 | Treats imported profiles as untrusted and rejects unknown or unsafe fields. | M |
| FR-PRF-06 | Applies a reviewed, tested profile automatically when one matches. | P2 |
| FR-PRF-07 | Records known issues, workarounds and tested configurations per profile. | P2 |

### 5.5 Launching (FR-LCH)

| ID | Requirement | Priority |
|---|---|---|
| FR-LCH-01 | Launches a configured Windows executable through the selected runtime. | M |
| FR-LCH-02 | Tracks the launched process tree. | M |
| FR-LCH-03 | Reports successful start where it can be determined, without claiming the game works. | M |
| FR-LCH-04 | Captures stdout, stderr and runtime logs for each launch. | M |
| FR-LCH-05 | Lets the user stop the game, including stuck processes. | M |
| FR-LCH-06 | Recovers cleanly from failed launches, leaving no orphaned processes. | M |
| FR-LCH-07 | Validates controller, audio and window behaviour for profiled games. | P2 |

### 5.6 Installation (FR-INS)

| ID | Requirement | Priority |
|---|---|---|
| FR-INS-01 | Lets the user choose a local Windows installer they legally obtained. | M |
| FR-INS-02 | Runs it through a guided flow inside a new or chosen prefix. | M |
| FR-INS-03 | Detects or lets the user select the installed executable and creates a profile. | M |
| FR-INS-04 | Lets the user add an already installed game without running an installer. | M |
| FR-INS-05 | Cleans up after a cancelled or failed installation. | M |

### 5.6a Windows apps (FR-APPS)

Added on 2026-12-24 at the maintainer's request (ADR 0031). Games remain the priority.

| ID | Requirement | Priority |
|---|---|---|
| FR-APPS-01 | Lists ordinary Windows apps on their own page, apart from games. | P2 |
| FR-APPS-02 | Installs an app from an `.exe` or `.msi` installer, or adds one already on the Mac. | P2 |
| FR-APPS-03 | Applies the launch settings an app needs to draw its window, without the user choosing them. | P2 |
| FR-APPS-04 | Never reports an idle app as frozen, and warns that force quitting does not save. | P2 |
| FR-APPS-05 | Makes no claim that a named app works without a recorded test. | P2 |

### 5.7 Diagnostics (FR-DIAG)

| ID | Requirement | Priority |
|---|---|---|
| FR-DIAG-01 | Records enough information to investigate any launch failure. | M |
| FR-DIAG-02 | Categorises failures: runtime missing, configuration error, missing dependency, known incompatibility, crash, unknown. | M (basic), P2 (full) |
| FR-DIAG-03 | Shows logs and troubleshooting suggestions in the Diagnostics screen. | M |
| FR-DIAG-04 | Exports a diagnostics bundle with credentials, tokens and personal paths redacted. | P2 |
| FR-DIAG-05 | Uploads nothing without explicit user action. | M |

### 5.8 Steam (FR-STM)

See section 7.

### 5.9 Compatibility system (FR-CMP)

| ID | Requirement | Priority |
|---|---|---|
| FR-CMP-01 | Displays a status per game: Verified, Partially working, Known issues, Untested, Incompatible. | M |
| FR-CMP-02 | Scopes every status to a tested configuration (hardware, macOS, runtime, profile version). | M |
| FR-CMP-03 | Never upgrades a status to Verified without a passing test record. | M |
| FR-CMP-04 | Communicates status with text and icon, not colour alone. | M |
| FR-CMP-05 | Accepts community compatibility reports through a template. | L |
| FR-CMP-06 | Requires review and reproduction before a community report becomes Verified. | L |

### 5.10 Documentation (FR-DOC)

| ID | Requirement | Priority |
|---|---|---|
| FR-DOC-01 | Documents supported hardware and macOS versions. | M |
| FR-DOC-02 | Documents build from source steps that a new developer can follow. | M |
| FR-DOC-03 | Documents setup, troubleshooting and known limitations. | M |

---

## 6. Compatibility statuses

| Status | Meaning |
|---|---|
| Verified | Passed the documented test protocol on a specified configuration. |
| Partially working | Launches and is playable, with documented functional limitations. |
| Known issues | A specific blocker is documented. |
| Untested | Not enough evidence. Default for everything. |
| Incompatible | A reproducible blocker prevents the required experience on the tested configuration. |

A status must never be generalised across Macs, runtime versions or macOS releases without evidence.

---

## 7. Steam integration

Steam is a major goal, but feasibility must be proven, not assumed.

### 7.1 Initial approach

Run the official Windows Steam client inside a dedicated prefix. The app manages that environment. Steam's own interface handles authentication, ownership checks, downloads and updates.

### 7.2 Requirements

| ID | Requirement | Priority |
|---|---|---|
| FR-STM-01 | Verify that the selected runtime runs the Windows Steam client on target hardware (spike). | P3 gate |
| FR-STM-02 | Create and manage a dedicated Steam prefix. | P3 |
| FR-STM-03 | User signs in only through the official Steam client UI. | P3 |
| FR-STM-04 | Install games through Steam where supported. | P3 |
| FR-STM-05 | Detect installed Steam games and associate them with profiles. | P3 |
| FR-STM-06 | Launch associated games from the app's library. | P3 |
| FR-STM-07 | Preserve Steam's normal ownership and update mechanisms. | P3 |
| FR-STM-08 | Show known compatibility status for Steam titles. | P3 |
| FR-STM-09 | Explore native macOS Steam library import as an enhancement only. | L |

### 7.3 Constraints

* No collection of Steam passwords, tokens or session data.
* No bypassing ownership checks, DRM or anti cheat.
* No promise that all Steam games work.
* Games needing incompatible anti cheat, proprietary launchers or unsupported dependencies may stay unavailable.
* Steam client updates may cause regressions; this must be monitored.
* Any automation must respect Steam's terms.

### 7.4 Acceptance

Validated only when a user can sign in through the official client, install a game they are entitled to, launch a supported title, and repeat the whole workflow after restarting the app.

---

## 8. User experience

### 8.1 Screens

* **Library:** installed games, status, actions.
* **Apps:** ordinary Windows apps, status, actions.
* **Add Game or Add App:** four steps in the window: choose, check, install, ready.
* **Game Details:** information, executable, runtime, known issues, launch options.
* **Runtime Manager:** installed runtimes, versions, health, updates.
* **Diagnostics:** logs, detected problems, suggestions, export.
* **Settings:** preferences, storage locations, updates, privacy.

### 8.2 Principles

* The normal workflow needs no technical knowledge.
* Advanced settings are available but never forced on users.
* Limitations are explained honestly.
* A started process is never reported as a working game.
* Failed installations are recoverable.
* No destructive change without warning.
* Diagnostics are always one click away.

---

## 9. Non functional requirements

| ID | Category | Requirement |
|---|---|---|
| NFR-REL-01 | Reliability | A failed launch never corrupts other profiles or prefixes. |
| NFR-REL-02 | Reliability | Runtime changes are recoverable where possible. |
| NFR-REL-03 | Reliability | App state persists across restarts and survives crashes (atomic writes). |
| NFR-SEC-01 | Security | All rules in `SECURITY.md` apply. |
| NFR-PERF-01 | Performance | UI stays responsive during installs and launches. |
| NFR-PERF-02 | Performance | Performance targets are set from real hardware measurements only. |
| NFR-MNT-01 | Maintainability | Runtime adapters are replaceable without UI changes. |
| NFR-MNT-02 | Maintainability | Game specific logic lives in profiles, not UI code. |
| NFR-MNT-03 | Maintainability | Configuration formats are versioned with migrations. |
| NFR-MNT-04 | Maintainability | Builds and tests are reproducible. |
| NFR-PRV-01 | Privacy | Core functionality works fully offline and locally. |
| NFR-PRV-02 | Privacy | Telemetry, if ever added, is opt in and documented. |
| NFR-ACC-01 | Accessibility | Full keyboard navigation and VoiceOver support. |
| NFR-ACC-02 | Accessibility | Readable status and error text; no colour only signals. |
| NFR-L10N-01 | Localisation | All UI strings in string catalogues from day one. |

---

## 10. MVP acceptance criteria

The MVP is complete when:

1. A developer can build the app from documented source instructions.
2. The app runs on a supported Apple Silicon Mac.
3. A user can configure a compatible Windows test application.
4. The app launches that executable through its runtime.
5. The app records enough diagnostic information to investigate failures.
6. Configuration survives app restarts.
7. Nothing requires buying a proprietary compatibility product or a paid cloud service.

A Windows game launching is the next milestone if the test executable does not exercise the graphics path.

---

## 11. Success metrics

* One complete end to end Windows application launch workflow.
* At least 3 to 5 games with documented, reproducible test results before declaring a gaming MVP.
* A clear status for every game listed as tested.
* Repeat launches succeed across a defined test suite.
* Useful diagnostics for every detectable launch failure.
* No unresolved critical security issues at release.
* External testers can follow the setup documentation unaided.
* Reproducible build and complete third party licence inventory.

Targets will be revised based on real measurements.

---

## 12. Risks

| Risk | Mitigation |
|---|---|
| Some games remain incompatible | Small, honest, tested library |
| Graphics translation bugs and performance regressions | Pin versions, regression tests, per game backend selection |
| Apple Silicon architecture complicates runtime choice | Phase 0 spikes before committing |
| Steam or game updates break configurations | Version tracking, regression runs, rollback |
| Anti cheat and DRM block games | Documented as Incompatible, never circumvented |
| Scope creep | Phase gates in `ROADMAP.md` |
| UI polish before runtime validation | Runtime first approach |
| Unreviewed AI generated code | Human review and tests required for every change |
| Diverging forks of upstream components | Prefer upstream, contribute fixes back |
| Underestimated support and regression load | Automate tests early; limit supported matrix |

---

## 13. Out of scope for the initial release

* Reimplementing Windows.
* Writing a CPU emulator.
* Building a DirectX translation engine.
* Guaranteeing compatibility with every Windows game.
* Circumventing DRM or anti cheat.
* Redistributing proprietary games or unauthorised runtime components.
* Cloud gaming.
* Paid cloud APIs or subscriptions for core functionality.
* Intel Macs and older macOS versions.

---

## 14. Open questions

| ID | Question | Resolve by |
|---|---|---|
| OQ-01 | Project name | Phase 1 |
| OQ-02 | Project licence (depends on runtime and linking choices) | End of Phase 0 |
| OQ-03 | First runtime: upstream Wine, a CrossOver source based Wine build, or Game Porting Toolkit based | End of Phase 0 |
| OQ-04 | Minimum macOS version | End of Phase 0 |
| OQ-05 | Can D3DMetal be used as a user installed component, and on what terms | End of Phase 0 |
| OQ-06 | Build fresh, or study or fork existing open source launchers (licence permitting) | End of Phase 0 |
| OQ-07 | Controller support approach | Phase 2 |
| OQ-08 | Distribution channel and update mechanism | Phase 4 |
