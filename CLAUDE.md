# CLAUDE.md

Guidance for Claude Code when working in this repository. Read this file at the start of every session before doing anything else.

## Project in one paragraph

We are building an open source, native macOS application (Swift and SwiftUI) that manages existing Windows compatibility technology (Wine based runtimes and graphics translation layers) so that users can install, configure, launch and troubleshoot selected Windows games on Apple Silicon Macs. We are a management layer. We do not reimplement Windows, write a CPU emulator or build a new DirectX translator. Every compatibility claim we make must be reproducible.

## Current phase

**Phase 0: Feasibility.** See `docs/ROADMAP.md`.

Do not build features that belong to a later phase. When a phase gate passes, the maintainer updates this line.

## Source of truth documents

| Topic | File |
|---|---|
| What we are building and why | `docs/PRD.md` |
| How we work and make decisions | `docs/APPROACH.md` |
| System design and module boundaries | `docs/ARCHITECTURE.md` |
| Security rules and threat model | `SECURITY.md` |
| Game profile format | `docs/PROFILE_SCHEMA.md` |
| Testing strategy | `docs/TESTING.md` |
| Phases, tasks and gates | `docs/ROADMAP.md` |
| Licences and third party components | `docs/LICENSING.md`, `THIRD_PARTY.md` |
| Architectural decisions | `docs/adr/` |
| Terminology | `docs/GLOSSARY.md` |

If documents disagree, `SECURITY.md` wins, then `docs/PRD.md`, then accepted ADRs, then everything else. Flag the conflict to the maintainer.

## Golden rules (never break these)

1. Never mark a game as verified because its process started. Verification follows `docs/TESTING.md`.
2. Never write code that bypasses DRM, anti cheat, licence checks or Steam ownership checks.
3. Never collect, store, autofill or log Steam (or any store) credentials. Users sign in through the official client only.
4. Never commit proprietary binaries: Windows games, Microsoft DLLs, D3DMetal, Game Porting Toolkit files or anything without a confirmed redistribution licence.
5. Never build shell commands by string concatenation. Use `Process` with an executable URL and an argument array. No `/bin/sh -c`.
6. Never execute anything a profile supplies unless the schema explicitly allows that field. Profiles are data, not scripts.
7. Never request administrator privileges, never suggest disabling SIP or Gatekeeper, and never strip quarantine attributes silently.
8. Never write log output that bypasses the `Redactor` in `DiagnosticsKit`.
9. Keep game specific logic in profiles, not in Swift code and never in views.
10. Ask before adding any dependency. Every dependency needs an entry in `THIRD_PARTY.md` and, if significant, an ADR.

## Tech stack

* Language: Swift 6 with strict concurrency checking enabled.
* UI: SwiftUI, with AppKit only where SwiftUI cannot do the job.
* Minimum OS: macOS 14 Sonoma on Apple Silicon (to be confirmed in Phase 0, see ADR backlog).
* Modules: Swift Package Manager local packages, with a thin Xcode app target.
* Tests: Swift Testing for new tests, XCTest where needed.
* Formatting and linting: `swift-format` and SwiftLint.
* Storage: JSON for shareable profiles, SQLite later if indexed data is needed (decision via ADR).

## Target repository layout

```
.
├── CLAUDE.md
├── README.md
├── SECURITY.md
├── CONTRIBUTING.md
├── THIRD_PARTY.md
├── App/                     # Xcode app target (SwiftUI entry point, assets)
├── Packages/
│   ├── CoreModels/          # Shared value types, IDs, errors
│   ├── RuntimeKit/          # Runtime detection and adapters
│   ├── PrefixKit/           # Windows prefix lifecycle
│   ├── ProfileKit/          # Profile schema, decoding, validation
│   ├── LaunchKit/           # Process supervision and launch pipeline
│   ├── DiagnosticsKit/      # Logging, redaction, export bundles
│   ├── PersistenceKit/      # Local storage
│   └── LibraryFeature/      # View models and SwiftUI views per feature
├── Profiles/                # Reviewed, versioned game profiles (JSON)
├── Schemas/                 # JSON Schema files for profiles
├── Spikes/                  # Throwaway feasibility experiments (Phase 0)
├── Scripts/                 # Build, lint and packaging scripts
├── TestFixtures/            # Small, licence safe Windows test executables and sample data
└── docs/
```

## Commands

These are created in Phase 1. Update this section as soon as they exist, and keep it accurate.

```bash
make bootstrap     # install tools (swift-format, SwiftLint)
make build         # build all packages and the app
make test          # run unit and integration tests
make lint          # formatting and lint checks
make spike-wine    # Phase 0: run the runtime feasibility script
```

## Coding standards

* Managers that own mutable state (`RuntimeManager`, `PrefixManager`, `LaunchSupervisor`) are actors.
* Only view models and views run on `@MainActor`. No blocking work on the main thread.
* Depend on protocols across module boundaries so that tests can inject fakes.
* No force unwraps or `try!` outside tests.
* Errors are typed enums conforming to `UserFacingError`, which provides a plain English message for the UI and a technical detail string for diagnostics.
* Use `os.Logger` with a subsystem per package, plus the file sink in `DiagnosticsKit`.
* File system paths are `URL`s, never raw strings. Resolve and validate before use.
* Public APIs get doc comments. Explain why, not what.
* UK English in documentation, comments and UI strings (colour, behaviour, licence as a noun).

## Workflow for every task

1. Read the relevant documents above for the area you are touching.
2. Plan first. State the goal, the files you will change, the tests you will add and the risks. Wait for approval on anything that crosses module boundaries, touches security, changes the profile schema or touches Steam.
3. Write or update tests before or alongside the implementation.
4. Make the smallest change that achieves the goal. One concern per pull request.
5. Run `make build`, `make test` and `make lint`. Fix what fails.
6. Update documentation, the ADR log and `THIRD_PARTY.md` when relevant.
7. Finish with a summary: what changed, what you ran, what you could not verify, and any follow ups.

## Honesty about verification

The environment you run in may not have Apple Silicon hardware, Rosetta 2, Wine or a GPU. Never imply that something was tested on real hardware when it was not. Say exactly which commands you ran and which checks still need the maintainer's Mac.

## When to stop and ask

* Any licence or redistribution question.
* Adding or upgrading a dependency.
* Changing the profile schema version.
* Anything that interacts with Steam, other stores, DRM or anti cheat.
* Anything that needs elevated privileges or changes macOS security settings.
* Any design choice not covered by an accepted ADR.
