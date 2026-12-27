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
* [x] P1.8 `LaunchKit`: launch pipeline, supervisor, stop and cleanup (FR-LCH-01 to 06).
* [x] P1.9 App shell: Library, Add Game (existing executable), Game Details, Diagnostics basics, Settings (FR-APP-01 to 06).
* [x] P1.10 Installer flow for a fixture installer (FR-INS-01 to 05).
* [x] P1.11 Build from source documentation.

**Gate:** MVP acceptance criteria 1 to 7 in `PRD.md` section 10 are met with fixture executables.

**Gate result (2026-10-12): passed.**

| Criterion | Evidence |
|---|---|
| 1. Build from documented instructions | `docs/BUILDING.md`; `make clean` then `make build`, `make test` and `make lint` all pass (56 seconds on an M5). Also passed in GitHub CI on 2026-10-13 (run 38399310839, macOS 15 runner) |
| 2. Runs on a supported Apple Silicon Mac | `build/Susi.app` used by the maintainer on an M5 with macOS 26.5.1 |
| 3. User can configure a test application | The maintainer added `d3d11-triangle.exe` through Add Game; the installer flow is covered by `RealInstallTests` |
| 4. Launches it through its runtime | Triangle shown and closed with exit code 0 through the app (launch records 2026-10-12 17:50 and 18:05 UTC), plus `RealLaunchTests` |
| 5. Records diagnostic information | Per launch `stdout.log`, `stderr.log` and `launch.json`, redacted; Diagnostics screen |
| 6. Configuration survives restarts | Library, launch options, search folders and preferred runtime reload after restart (`AppModelTests`; the maintainer's library survived app restarts) |
| 7. Nothing proprietary or paid required | Wine (LGPL), DXMT v0.80 (MIT), FreeType, MinGW w64, Homebrew, Xcode |

The test executable exercises the Direct3D 11 graphics path, so the graphics milestone in PRD section 10 is also reached with fixtures. Real games are Phase 2.

---

## Phase 2: First gaming MVP (target months 2 to 3)

* [ ] P2.1 Select 8 to 10 candidate games (mix of DirectX 9, 11, 12; no anti cheat; legally owned by the tester).
* [ ] P2.2 Test graphics backends per candidate; record results.
* [ ] P2.3 Multiple runtime versions side by side (FR-RT-05) and verified downloads (FR-RT-06). Side by side done 2026-10-14 (any number of runtimes detected, a default plus a per game choice). Downloads deferred by the maintainer until the repository is public (Phase 4), because hosting our Wine build carries LGPL source duties.
* [x] P2.4 Prefix backup and restore (FR-PFX-04). Done 2026-10-14: Game Details, Windows Environment section.
* [x] P2.5 Catalogue profiles with matching and auto apply (FR-PRF-06, 07). Done: matched by executable SHA 256 when a game is added; graphics settings and Windows components applied; known issues and tested configurations in the profile, each backed by a checked test record.
* [x] P2.6 Dependency installation from the allowlist. Done 2026-10-14: `vcrun2022` from Microsoft, pinned SHA 256, approved by the maintainer.
* [x] P2.7 Failure classification across categories (FR-DIAG-02) and diagnostics export (FR-DIAG-04). Done 2026-10-14.
* [ ] P2.8 Controller, audio and window behaviour checks (FR-LCH-07). Fixtures `audio-tone`, `controller-input` and `window-modes` pass on our build (2026-10-14); a real controller still to be tried. Per game checks are step `inputAudioDisplay` of each test record.
* [x] P2.9 Run the test protocol and publish records. Four records, all partially working: Superposition, people watching, Heaven, Valley (2026-10-13 and 14).

**Gate:** 3 to 5 games with reproducible test records at Verified or Partially working.

**Gate result (2026-10-14): passed**, at the honest minimum.

| Title | Kind | Record | Status and main evidence |
|---|---|---|---|
| Unigine Superposition 1.1 | Benchmark, 64 bit | `test-records/unigine-superposition/2026-10-13.json` | Partially working: about 60 to 65 FPS at 1080p Medium; launcher on wined3d, benchmark on DXMT |
| people watching v0.7 | Game, 64 bit Unity | `test-records/people-watching/2026-10-13.json` | Partially working: played with mouse and sound (needs patch 0002); keyboard and relaunch not checked |
| Unigine Heaven 4.0 | Benchmark, 32 bit | `test-records/unigine-heaven/2026-10-14.json` | Partially working: full benchmark, score 1044, 41.4 FPS average at 720p Medium |
| Unigine Valley 1.0 | Benchmark, 32 bit | `test-records/unigine-valley/2026-10-14.json` | Partially working: just under 40 FPS with drops, sound must be off |

Every record is checked by `ProfileValidator` against its catalogue profile (`ProfileCatalogueTests`), and the app ships both.

Honest limits, carried into later work:

* Three of the four are benchmarks from one developer; only one is a game. More free games (or bought ones) are needed for a convincing catalogue.
* None is verified: each misses at least one check (sound by ear, full screen, keyboard or relaunch).
* P2.1 has 7 candidates rather than 8 to 10, and P2.8's controller test still needs real hardware.
* 32 bit programs work in some cases (Heaven, Valley) and fail in others (an Inno Setup installer, a 32 bit Unity game); see `docs/GAME_TESTS.md`.

---

## Phase 3: Steam integration (target months 3 to 4, contingent on P0.5)

* [x] P3.1 Re validate the Steam client in the current runtime (FR-STM-01). 2026-10-14: installs, updates and shows its sign in window with patch 0003. An intermittent first update crash (3 of 5 runs while downloads were slow, 0 of 12 later) is handled in P3.2 by restarting Steam when its update stalls.
* [x] P3.2 Dedicated Steam prefix management (FR-STM-02, FR-PFX-06). Done 2026-10-14 (ADR 0011): Set Up Steam in the Library; Steam is the reserved `steam` entry with its own prefix; its first update is watched and restarted if it stalls. Real test: setup, first update and sign in browser in about 4.5 minutes.
* [x] P3.3 Launch Steam client from the app; user signs in through Steam (FR-STM-03). 2026-10-15: the maintainer started Steam with Play in the Library and signed in in Steam's own window; Susi never saw the credentials. A free game installed through Steam (Supermarket Together, 64 bit Unity) ran with Direct3D 11 on DXMT once the Steam entry had a program override for it; with wined3d it could not create a Direct3D 11 device. Found: closing Steam's window or pressing Command Q only hides it, `steam.exe -shutdown` quits it, and Susi loses track of a running Steam after Susi restarts. These go into P3.4 and P3.5.
* [x] P3.4 Detect installed Steam games by reading library manifests (read only, no session data) and associate profiles (FR-STM-05). Done 2026-10-15 (ADR 0012): only app id, name and install folder are read; catalogue profiles match by `identifiers.steamAppId`; Find Steam Games in the Library, plus at start up and when Steam stops.
* [x] P3.5 Launch associated games from the library (FR-STM-06). Done 2026-10-15 (ADR 0012): Play asks Steam to start the game (`-applaunch`), Susi follows the game's processes and Stop ends only the game; the Steam prefix defaults to DXMT with Steam's own programs on Wine's own Direct3D; Stop on Steam asks it to quit; a Steam that is already running is followed after Susi restarts. Real tests passed with Supermarket Together. A warning now appears when a typed program name matches no file.
* [x] P3.6 Document unsupported launchers, DRM and anti cheat. Done 2026-10-15: `docs/UNSUPPORTED.md`, linked from the README.

**Gate:** Steam acceptance criteria in `PRD.md` 7.4 met for validated titles.

**Gate result (2026-10-15): passed**, with one title.

| Criterion (PRD 7.4) | Evidence |
|---|---|
| Sign in through the official client | The maintainer signed in in Steam's own window (P3.3); Susi never saw the login |
| Install a game they are entitled to | Supermarket Together (free, app 2709570), installed by the maintainer through Steam in Susi |
| Launch a supported title | Play in Susi's Library started it through Steam; record `test-records/supermarket-together/2026-10-15.json`, partially working: smooth, controls and sound work, no crashes |
| Repeat after restarting the app | After Susi restarted, it found the game again and Play started it (maintainer, 2026-10-15); `RealSteamGameTests` also checks a restarted model |

Honest limits: one title only; saving and loading, full screen and app switching not checked; no frame rate measured.

---

## Graphics track: big games (maintainer priority from 2026-10-15)

The maintainer chose to make recent, demanding games run before the public steps of Phase 4, so Susi can show them. The goal is that any game runs when the technology allows it; profiles only record what was tested.

* [x] G1 Vulkan through MoltenVK in our Wine build (ADR 0013). Done 2026-10-15: `vulkan-clear` test program passes on the Apple M5; all other fixtures and the real launch, install and Steam tests pass on `~/Wine/wine-11.0-vulkan`.
* [x] G2 A free Vulkan game tested end to end. 2026-10-15: Freedoom on GZDoom 4.14.2 ran a level with GZDoom's Vulkan renderer on the Apple M5; the maintainer played it briefly (`docs/GAME_TESTS.md`).
* [x] G3 Direct3D 12. Done 2026-10-16 23:00: the Wukong benchmark ran in full with Direct3D 12 on the user's own D3DMetal 3.0 through Susi's settings (80 FPS average, "DX12 On"), with frame generation off; with it on, D3DMetal faults and Wine freezes. Earlier, 2026-10-16: the Wukong benchmark ran in full (60 FPS average) on DXMT with Direct3D 12 switched off; on D3DMetal it froze, so Direct3D 12 itself is still unproven with a real game. 2026-10-16: D3DMetal 3.0 through Susi (ADR 0014) started the Wukong benchmark (D3DMetal adapter seen, dark scene drawn); a full run is still to come. 2026-10-15: Wine's own Direct3D 12 (vkd3d) on MoltenVK passes the new `d3d12-clear` test; the user's own D3DMetal (Game Porting Toolkit 4.0 beta 3) crashes with our Wine because it expects a CrossOver style Wine (`docs/GAME_TESTS.md`). A CrossOver source based runtime was built (`build-wine.sh … crossover`), but D3DMetal still crashes at start and the Wukong benchmark never showed a window on vkd3d. Next: learn from open source D3DMetal setups (Gcenx), without looking inside Apple's binaries.
* [ ] G4 Rockstar Games Launcher, then GTA V (Legacy, Direct3D 11) and Red Dead Redemption 2 (Vulkan), once the maintainer owns them.

---

## Phase 4: Alpha and community testing (target months 4 to 5)

* [ ] P4.1 Diagnostics export polish and recovery tools. Started 2026-10-18: Repair… in Game Details (Wine's prefix update plus private folders, nothing deleted), Show Saves in Finder.
* [ ] P4.2 Regression testing process and schedule. Started 2026-10-18: `make real-tests` and the routine in `docs/TESTING.md` section 2.5.
* [ ] P4.3 Install and update reliability; signed and notarised builds.
* [ ] P4.4 Public compatibility matrix. Started 2026-10-18: `docs/COMPATIBILITY.md`, generated by `make compatibility` and checked by `make test`; publishing waits for the repository going public.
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
