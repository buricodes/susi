# Testing Strategy

Two kinds of testing matter here: **software testing** (does our code behave correctly) and **compatibility testing** (does a game work on a given configuration). They are separate, and the second can only happen on real Apple Silicon hardware.

---

## 1. Software testing

### 1.1 Layers

| Layer | What | Where | Runs in CI |
|---|---|---|---|
| Unit | Pure logic: validation, redaction, matching, migrations, command building, failure classification | Each package's `Tests/` | Yes |
| Integration | Kits working together with fakes for process, file system and network | `Packages/*/Tests/Integration` | Yes |
| Runtime integration | Real runtime launches a small test executable | `TestFixtures/` plus a script | Only on a self hosted Apple Silicon runner or locally |
| UI | Key flows (add game, launch, view diagnostics) | Xcode UI tests | Later phases |

### 1.2 Rules

* New logic needs tests. Bug fixes need a test that failed before the fix.
* Security critical code (validator, redactor, path resolution, download verification) aims for full branch coverage and includes malicious inputs.
* Tests never use real credentials, real tokens or copyrighted game files.
* Fakes over mocks: prefer simple fake implementations of the protocols in `ARCHITECTURE.md` section 8.

### 1.3 Test fixtures

* Small Windows executables we build ourselves from source in this repository (for example a console "hello", a GUI window, a simple DirectX sample), with their source and build instructions, so licensing is clean.
* Sample profiles: valid ones and deliberately malicious ones.
* Synthetic log samples for the redactor and classifier.

---

## 2. Compatibility testing

### 2.1 Test protocol for a game

A game test is a scripted, repeatable checklist run by a human (automation later where possible):

1. Record configuration: Mac model, chip, RAM, macOS build, runtime id and version, profile id and version, graphics backend, game version, store.
2. Fresh prefix created by the app using the profile.
3. Install or import the game through the app.
4. Launch from the app. Record time to main menu.
5. Reach the main menu, start gameplay, play for a defined period (for example 15 minutes), save, quit to desktop.
6. Relaunch and load the save.
7. Check: input (keyboard, mouse, controller if supported), audio, display modes (windowed, full screen), alt tab or app switching, exit cleanly.
8. Record performance observations (average frame rate if measurable, notable stutter).
9. Attach redacted diagnostics.

### 2.2 Result to status mapping

| Result | Status |
|---|---|
| All steps pass on the recorded configuration | Verified (for that configuration only) |
| Playable, with documented non blocking issues | Partially working |
| A step fails with an identified cause | Known issues |
| Cannot reach gameplay, reproducible, cause understood (for example anti cheat) | Incompatible |
| Not run | Untested |

### 2.3 Test records

Stored as JSON under `test-records/<profile id>/<date>.json`, referenced from the profile. A record includes the configuration, each checklist step with pass or fail and notes, and the tester. Records are never edited after the fact; new tests create new records.

Format (schema version 1, read by `TestRecordLoader` in ProfileKit; unknown fields are rejected, files over 64 KB are rejected):

| Field | Meaning |
|---|---|
| `schemaVersion` | `1` |
| `profileId`, `profileVersion` | The profile and version that was tested |
| `testedOn` | `YYYY-MM-DD`, the same as the profile's tested configuration |
| `tester` | Who ran the test (1 to 200 characters) |
| `configuration` | `macModel`, `chip`, `macOSVersion`, `runtimeId`, `runtimeVersion`, `runtimeBuild` (patches and translation layers), `graphicsBackend`, optional `programOverrides`, `titleVersion`, `source`, `executableSHA256` |
| `steps` | Each of the nine steps exactly once: `configuration`, `freshPrefix`, `install`, `launch`, `play`, `relaunch`, `inputAudioDisplay`, `performance`, `diagnostics`; each with `result` (`pass`, `fail`, `notRun`) and `notes` (up to 500 characters) |
| `performance` | A one line summary, such as a frame rate |

The validator links records to statuses (`docs/PROFILE_SCHEMA.md` section 3a), so a profile cannot claim more than its records show. `make app` copies `test-records/` into the app beside `Profiles/`.

### 2.4 Regression testing

* Maintain a regression suite of verified games plus the fixture executables.
* Re run when: the runtime version changes, macOS updates, the profile changes, or before each release.
* A regression downgrades the status until resolved, with a link to the issue.

### 2.5 Regression routine on the maintainer's Mac

CI cannot run Wine, so these are run by hand. `make real-tests` runs every real Wine test whose inputs are on the Mac.

| Change | Run |
|---|---|
| Any change to `LaunchKit`, `PrefixKit`, `RuntimeKit` or the launch flow in `LibraryFeature` | `make real-tests` |
| A new or rebuilt Wine runtime | `make real-tests` with `RUNTIMEKIT_WINE` or `LIBRARYFEATURE_CROSSOVER_WINE` pointing at it, and `make spike-wine WINE=… LABEL=…` |
| A new packed runtime | `make real-tests` with `LIBRARYFEATURE_RUNTIME_ARCHIVE` set |
| Steam integration | `make real-tests` with `LAUNCHKIT_STEAM_PREFIX` and `LAUNCHKIT_STEAM_APP_ID` set (needs the maintainer's signed in Steam) |
| A profile or test record | `make compatibility`, then the game's test protocol (2.1) |
| macOS update | `make real-tests` and one short play of each partially working game |

---

## 3. CI

* GitHub Actions on macOS runners: build, unit and integration tests, lint, format check, licence inventory check.
* Runtime integration tests run on a self hosted Apple Silicon machine when available, otherwise locally by the maintainer before merging relevant changes.
* `main` is protected: required checks must pass.
