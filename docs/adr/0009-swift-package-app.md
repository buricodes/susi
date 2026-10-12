# ADR 0009: The app is a Swift package, packaged by a script

* **Status:** Accepted
* **Date:** 2026 10 12
* **Deciders:** maintainer (chose option A on 2026 10 12)
* **Related requirements:** FR-APP-01, FR-DOC-02, NFR-MNT-04, ADR 0001

## Context

`CLAUDE.md` planned a thin Xcode app target. Xcode project files (`project.pbxproj`) are large, machine written and hard to review or write by hand, and every other module is already a Swift package.

## Options considered

1. **Swift package app.** An `App` package with one executable target; `Scripts/build-app.sh` assembles `Susi.app`. Xcode opens `App/Package.swift` directly to edit, run and debug. No new tools.
2. **XcodeGen.** Generates an Xcode project from a YAML file. Adds a dependency and an extra step before opening Xcode.
3. **Hand written Xcode project.** Hard to review and easy to break.

## Decision

Option 1. `App/` holds a Swift package whose executable target is the SwiftUI entry point; all screens live in `Packages/LibraryFeature`. `make app` builds `build/Susi.app` with `App/Info.plist` and an ad hoc signature; `make run` opens it.

## Consequences

* No generated project files in the repository; the build is plain `swift build`.
* App resources such as an icon, asset catalogues and a String Catalog need handling in the packaging script or package resources, and are added when needed.
* Developer ID signing, the Hardened Runtime and notarisation are added to the packaging script in Phase 4.
* Revisit if we need Xcode only features that Swift packages cannot provide (for example certain extensions).
