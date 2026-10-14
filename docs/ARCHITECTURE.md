# Architecture

This document describes the target architecture. Phase 0 findings may change details; any change is recorded as an ADR and reflected here.

---

## 1. Overview

```mermaid
flowchart TB
    subgraph App["App (SwiftUI, @MainActor)"]
        UI[Views] --> VM[View models]
    end
    VM --> LS[LaunchKit: LaunchSupervisor]
    VM --> RM[RuntimeKit: RuntimeManager]
    VM --> PM[PrefixKit: PrefixManager]
    VM --> PRF[ProfileKit: ProfileStore and Validator]
    VM --> DX[DiagnosticsKit]
    LS --> RM
    LS --> PM
    LS --> PRF
    LS --> DX
    RM --> ADP[Runtime adapters]
    ADP --> WINE[(Compatibility runtime: Wine based)]
    PM --> FS[(Prefixes on disk)]
    PRF --> PS[PersistenceKit]
    RM --> PS
    PM --> PS
    DX --> LOGS[(Logs and bundles)]
```

Dependency rule: arrows point one way only. Feature code depends on kits; kits never depend on the app. `CoreModels` is depended on by everything and depends on nothing.

---

## 2. Modules

| Package | Responsibility | Depends on |
|---|---|---|
| `CoreModels` | IDs, value types, `UserFacingError`, shared enums such as `CompatibilityStatus` | none |
| `DiagnosticsKit` | Logging, `Redactor`, log files per launch, failure classification, export bundles | CoreModels |
| `PersistenceKit` | Atomic JSON storage, schema versions and migrations, later SQLite | CoreModels |
| `ProfileKit` | Profile schema types, decoding, validation, matching, profile store | CoreModels, PersistenceKit |
| `RuntimeKit` | Runtime detection, metadata, adapters, downloads and verification, Rosetta check | CoreModels, DiagnosticsKit, PersistenceKit |
| `PrefixKit` | Prefix creation, tracking, backup and restore, isolation | CoreModels, RuntimeKit, DiagnosticsKit, PersistenceKit |
| `LaunchKit` | Launch pipeline, process supervision, stop and cleanup, launch results | all kits above |
| `LibraryFeature` (and other feature packages) | View models and SwiftUI views for each screen | kits |
| `App` | Entry point, dependency wiring, app lifecycle, menus, settings scene | feature packages |

---

## 3. Key abstractions

```swift
public protocol CompatibilityRuntime: Sendable {
    var id: RuntimeID { get }
    var installation: URL { get }
    func healthCheck() async -> RuntimeHealth
    func makeCommand(running program: WindowsProgram, prefix: URL) -> ProcessCommand
    func initialisePrefix(at prefix: URL) async throws
}

public struct ProcessCommand: Sendable, Equatable {
    public let executable: URL
    public let arguments: [String]
    public let environment: [String: String]
    public let workingDirectory: URL?
}

public protocol ProcessRunner: Sendable {
    func run(_ command: ProcessCommand, timeout: Duration) async throws -> ProcessResult
}

public protocol Redacting: Sendable {
    func redact(_ text: String) -> String
}
```

As built in P1.6: `ProcessCommand` (named `LaunchCommand` in early drafts) is used for every process the app starts, never a shell string. Version and architecture come from `healthCheck()` because finding them needs to run Wine. Rosetta detection is part of the health check and runtime discovery is the concrete `WineRuntimeDetector`; separate protocols were dropped because nothing needed to fake them (tests fake `ProcessRunner` instead).

`ValidatedProfile` can only be constructed by `ProfileValidator` (a concrete struct in `ProfileKit`), so code that launches a game cannot accidentally accept an unvalidated profile. A protocol for the validator was dropped: no fake could create a `ValidatedProfile` from outside `ProfileKit`, which is the point.

---

## 4. Components in detail

### 4.1 Application layer

* SwiftUI with the Observation framework (`@Observable` view models).
* `NavigationSplitView`: sidebar (Library, Runtimes, Diagnostics), content list, detail.
* Views contain no business logic. View models call kits through protocols.
* All strings in a String Catalog. All interactive elements have accessibility labels.

### 4.2 Runtime manager (`RuntimeKit`)

* `RuntimeManager` actor keeps the list of installed runtimes and their health.
* Runtimes stored under `Application Support/<bundle id>/Runtimes/<runtime id>/<version>/`.
* Each runtime directory contains a `runtime.json` manifest: id, version, source URL, SHA 256, architecture, installed date.
* Downloads: pinned manifest, verify signature and checksum, extract to temp, verify, atomic move.
* Rollback: keep the previous version until the new one passes a health check.

### 4.3 Prefix manager (`PrefixKit`)

* One prefix per game by default under `Application Support/<bundle id>/Prefixes/<prefix id>/`, with Wine's files in a `wine/` subfolder (the `WINEPREFIX`) beside `prefix.json`.
* `prefix.json` records: id, created with runtime version, last used runtime version, owning game id, created date.
* Backups are compressed copies of registry files and selected configuration, stored inside the prefix folder (`backups/<timestamp>/`) so they are deleted with it (`Packages/PrefixKit/README.md`).
* Destructive operations require an explicit confirmation token from the UI.

### 4.4 Game profile manager (`ProfileKit`)

* Two kinds of profile:
  * **Catalogue profiles:** reviewed JSON shipped in `Profiles/`, read only.
  * **User profiles:** the user's own game entries, which may reference a catalogue profile and add overrides.
* Matching: by store id (for example Steam app id), then executable hash, then executable name plus folder structure rules.
* Schema is defined in `docs/PROFILE_SCHEMA.md` and `Schemas/`.

### 4.5 Launch pipeline (`LaunchKit`)

```
LaunchRequest
  -> resolve user profile and catalogue profile
  -> validate (ProfileValidator)
  -> check runtime health (RuntimeManager)
  -> ensure prefix exists and matches runtime (PrefixManager)
  -> build LaunchCommand (runtime adapter)
  -> start Process with stdout and stderr piped to per launch log files (via Redactor)
  -> supervise: running, exited(code), crashed, timed out
  -> classify outcome (DiagnosticsKit)
  -> LaunchResult to view model
```

* `LaunchSupervisor` actor owns running sessions and can terminate the whole process tree (including `wineserver` for that prefix) on stop.
* "Started" means the process is alive after a short threshold. It never means "works".

### 4.6 Graphics compatibility

* Selected per profile through `graphics.backend`, with optional per program exceptions in `graphics.programOverrides`, mapped by the runtime adapter to concrete configuration (`CompatibilityRuntime.applyLaunchSettings`; for Wine, `DllOverrides` and `AppDefaults` registry settings written before each launch).
* Backends are not assumed interchangeable; each runtime adapter declares which backends it supports.
* Candidates to evaluate in Phase 0 and 2: D3DMetal (if usable on acceptable terms as a user installed component), Wine's built in paths, DXVK over MoltenVK.

### 4.7 Diagnostics

* Per launch directory: `Logs/<game id>/<timestamp>/` containing `stdout.log`, `stderr.log`, `launch.json` (redacted command, environment allowlist, versions, outcome).
* Failure classifier: rule based pattern matching on exit codes (`LaunchOutcome.failureCategory`) and log signatures (`DiagnosticsKit.LogClassifier`), mapped to categories in PRD FR-DIAG-02.
* Export bundle: zip of allowlisted, redacted files plus `report.json` (Mac model, macOS version, runtimes with version or problem, which covers Rosetta, the game's settings and findings). Details in `Packages/DiagnosticsKit/README.md`.

### 4.8 Persistence

* `AtomicFileStore`: write to temporary file in the same directory, `fsync`, rename.
* Every stored document has a `schemaVersion`. Migrations are pure functions tested with fixtures.
* SQLite only when an indexed query is needed (decided by ADR).

---

## 5. On disk layout

```
~/Library/Application Support/<bundle id>/
├── settings.json
├── library.json               # user game entries
├── Runtimes/<id>/<version>/
├── Downloads/                 # Windows component installers, named by SHA 256
├── Prefixes/<prefix id>/      # prefix.json, wine/, backups/<timestamp>/
├── Profiles/                  # user and cached catalogue profiles
└── Logs/<game id>/<timestamp>/
```

---

## 6. Concurrency model

* Swift 6 strict concurrency.
* Actors: `RuntimeManager`, `PrefixManager`, `LaunchSupervisor`, `ProfileStore`.
* View models are `@MainActor @Observable`.
* Long work uses structured concurrency and supports cancellation (installs, downloads, launches).
* Process output is read asynchronously and streamed to log files and, optionally, the Diagnostics view.

---

## 7. Error model

```swift
public protocol UserFacingError: Error, Sendable {
    var category: FailureCategory { get }
    var userMessage: String { get }       // plain English, localised
    var technicalDetail: String { get }   // for logs and diagnostics, redacted
    var suggestedActions: [SuggestedAction] { get }
}
```

---

## 8. Testing seams

* File system access behind a `FileSystem` protocol.
* Process launching behind a `ProcessRunner` protocol, with a fake that simulates exit codes and output.
* Clock behind a `Clock` for timeouts.
* Network behind a `Downloader` protocol.

See `docs/TESTING.md`.

---

## 9. Extension points (later)

* Additional runtime adapters.
* Additional store integrations (Steam first).
* Community profile repository sync with signature verification.
