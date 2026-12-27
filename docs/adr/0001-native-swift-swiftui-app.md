# ADR 0001: Native Swift and SwiftUI application

* **Status:** Accepted
* **Date:** 2026 10 12
* **Related requirements:** FR-APP-01, NFR-ACC-01, NFR-MNT-01

## Context

The product must feel like a native Mac app, support accessibility, and integrate with macOS signing, notarisation and system APIs.

## Options considered

1. Swift and SwiftUI: native look, first class accessibility, direct access to macOS APIs. Mac only.
2. Electron or Tauri: cross platform, web skills, but heavier and less native.
3. Qt: cross platform, native feeling widgets, but licensing and Swift interop considerations.

## Decision

Swift 6 and SwiftUI, with AppKit where needed, organised as local Swift packages with a thin Xcode app target.

## Consequences

Mac only by design, which matches the scope. Contributors need Swift knowledge. Strict concurrency adds rigour and some friction.
