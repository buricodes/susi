# PersistenceKit

Saves app state as versioned JSON files with atomic writes (roadmap item P1.4; NFR-REL-03; `SECURITY.md` threat T13). Depends only on `CoreModels`.

## Types

| Type | Purpose |
|---|---|
| `VersionedDocument` | Protocol for anything saved: `Codable`, `Sendable`, with a `schemaVersion` and an optional `upgrade(from:fileContents:)` |
| `JSONDocumentStore` | Saves and loads documents by name in one directory |
| `PersistenceError` | Errors with plain English messages, conforming to `UserFacingError` |

## File format

Each document is one file, `<name>.json`, holding an envelope:

```json
{
  "document" : { "theme" : "dark" },
  "schemaVersion" : 1
}
```

Keys are sorted and the JSON is pretty printed, so files are stable and readable in diffs. Dates use ISO 8601.

## Behaviour

* **Atomic writes.** `save` uses `Data.write(to:options: .atomic)`: the data goes to a temporary file that then replaces the old one in a single step. A crash leaves either the old file or the new one, never a partial file.
* **Missing files.** `load` returns `nil`, so callers decide what a first run looks like.
* **Same version.** Decoded directly.
* **Older version.** `load` calls the document type's `upgrade(from:fileContents:)` with the whole file, so the type can decode its old shape and convert it. The default refuses with `unsupportedVersion`, so a type without an upgrade never misreads an old file.
* **Newer version.** Always refused with `unsupportedVersion`; an older app must never guess at a newer format.
* **Damaged files.** Reported as `corrupt`, never silently replaced.
* **Safe names.** Names go through `CoreModels.SafePathComponent` before `.json` is added, so a name cannot escape the directory or create a hidden `.json` file.

Upgraded documents are not written back automatically; the caller saves them when it next changes them. Backups before migrations (`SECURITY.md` T13) are deferred to the first real migration, with prefix backups in roadmap item P2.4.
