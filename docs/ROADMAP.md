# Roadmap

Planning estimates, not deadlines. Each phase ends with a gate. Do not start a phase until the previous gate has passed. Each task references requirement IDs from `PRD.md`.

---

## Phase 0: Feasibility (target weeks 1 to 2)

**Goal:** prove a runtime works on target hardware and understand the licence landscape.

* [x] P0.1 Set up development environment: Xcode, command line tools, Rosetta 2, Homebrew (optional). Record versions in `docs/FEASIBILITY.md`.
* [x] P0.2 Create the repository skeleton (this documentation set, `.gitignore`, empty `Spikes/`).
* [x] P0.3 Build three fixture executables from source: console hello, GUI window, DirectX 11 triangle. Document toolchain (for example MinGW cross compilation) in `TestFixtures/README.md`.
* [x] P0.4 Spike each candidate runtime route from `APPROACH.md` 3.2. Run each fixture. Record results.
* [x] P0.5 Spike: does the Windows Steam client start and show its login screen in the best runtime? (Do not log in during automated runs.)
* [x] P0.6 Survey prior art (status, licence, approach) and summarise.
* [x] P0.7 Licence review of every candidate component. Fill in `THIRD_PARTY.md`.
* [x] P0.8 Write `docs/FEASIBILITY.md` and draft ADRs: first runtime, minimum macOS, project licence, first graphics path.

**Gate:** at least one runtime route runs the console and GUI fixtures reproducibly on target hardware; licence implications are documented; ADRs accepted.

---

## Phase 1: Core prototype (target weeks 3 to 6)

**Goal:** an app that launches a configured Windows executable end to end.

* [x] P1.1 Package structure, Makefile, lint and format configuration, CI build (FR-DOC-02, NFR-MNT-04).
* [x] P1.2 `CoreModels`: IDs, `UserFacingError`, `CompatibilityStatus`, `FailureCategory`.
* [x] P1.3 `DiagnosticsKit`: logger, `Redactor` with tests, per launch log directory (FR-LCH-04, FR-DIAG-01).
* [x] P1.4 `PersistenceKit`: atomic JSON store with schema versions (NFR-REL-03).
* [x] P1.5 `ProfileKit`: schema v1 types, JSON Schema file, validator with malicious input tests (FR-PRF-01, 04, 05).
* [x] P1.6 `RuntimeKit`: detector, Rosetta check, adapter for the chosen runtime, health check (FR-RT-01 to 04).
* [x] P1.7 `PrefixKit`: create and track prefixes, one per game (FR-PFX-01 to 03, 05).
* [ ] P1.8 `LaunchKit`: launch pipeline, supervisor, stop and cleanup (FR-LCH-01 to 06).
* [ ] P1.9 App shell: Library, Add Game (existing executable), Game Details, Diagnostics basics, Settings (FR-APP-01 to 06).
* [ ] P1.10 Installer flow for a fixture installer (FR-INS-01 to 05).
* [ ] P1.11 Build from source documentation.

**Gate:** MVP acceptance criteria 1 to 7 in `PRD.md` section 10 are met with fixture executables.

---

## Phase 2: First gaming MVP (target months 2 to 3)

* [ ] P2.1 Select 8 to 10 candidate games (mix of DirectX 9, 11, 12; no anti cheat; legally owned by the tester).
* [ ] P2.2 Test graphics backends per candidate; record results.
* [ ] P2.3 Multiple runtime versions side by side (FR-RT-05) and verified downloads (FR-RT-06).
* [ ] P2.4 Prefix backup and restore (FR-PFX-04).
* [ ] P2.5 Catalogue profiles with matching and auto apply (FR-PRF-06, 07).
* [ ] P2.6 Dependency installation from the allowlist.
* [ ] P2.7 Failure classification across categories (FR-DIAG-02) and diagnostics export (FR-DIAG-04).
* [ ] P2.8 Controller, audio and window behaviour checks (FR-LCH-07).
* [ ] P2.9 Run the test protocol and publish records.

**Gate:** 3 to 5 games with reproducible test records at Verified or Partially working.

---

## Phase 3: Steam integration (target months 3 to 4, contingent on P0.5)

* [ ] P3.1 Re validate the Steam client in the current runtime (FR-STM-01).
* [ ] P3.2 Dedicated Steam prefix management (FR-STM-02, FR-PFX-06).
* [ ] P3.3 Launch Steam client from the app; user signs in through Steam (FR-STM-03).
* [ ] P3.4 Detect installed Steam games by reading library manifests (read only, no session data) and associate profiles (FR-STM-05).
* [ ] P3.5 Launch associated games from the library (FR-STM-06).
* [ ] P3.6 Document unsupported launchers, DRM and anti cheat.

**Gate:** Steam acceptance criteria in `PRD.md` 7.4 met for validated titles.

---

## Phase 4: Alpha and community testing (target months 4 to 5)

* [ ] P4.1 Diagnostics export polish and recovery tools.
* [ ] P4.2 Regression testing process and schedule.
* [ ] P4.3 Install and update reliability; signed and notarised builds.
* [ ] P4.4 Public compatibility matrix.
* [ ] P4.5 Issue templates in use; invite external testers.

**Gate:** external testers install and play a verified game following documentation only.

---

## Phase 5: Release candidate (month 6 and beyond)

* [ ] P5.1 Security review against `SECURITY.md`.
* [ ] P5.2 Licence review and complete notices.
* [ ] P5.3 Packaging, signing, notarisation, update mechanism.
* [ ] P5.4 Critical compatibility fixes.
* [ ] P5.5 Supported configuration documentation.
* [ ] P5.6 Release process documentation.

**Gate:** no unresolved critical security issues; complete licence inventory; reproducible release build.
