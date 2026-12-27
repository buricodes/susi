# Packages

Local Swift Package Manager packages, one per module. See `docs/ARCHITECTURE.md` for module boundaries.

| Package | Purpose |
|---|---|
| `CoreModels` | Shared value types, IDs and errors |
| `RuntimeKit` | Runtime detection and adapters |
| `PrefixKit` | Windows prefix lifecycle |
| `ProfileKit` | Profile schema, decoding and validation |
| `LaunchKit` | Process supervision and the launch pipeline |
| `DiagnosticsKit` | Logging, redaction and export bundles |
| `PersistenceKit` | Local storage |
| `LibraryFeature` | View models and SwiftUI views per feature |

Each package is a separate Swift package with its own `Package.swift`, platform macOS 15 (ADR 0006) and Swift 6 language mode. The `Makefile` finds packages automatically, so a new package needs no Makefile change.

Created so far: `CoreModels`, `DiagnosticsKit`, `PersistenceKit`, `ProfileKit`, `RuntimeKit`, `PrefixKit`, `LaunchKit`, `LibraryFeature`.
