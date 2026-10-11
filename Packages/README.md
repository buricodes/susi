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

Created in Phase 1 (roadmap item P1.1). Empty during Phase 0.
