# PrefixKit

Creates and tracks one Wine prefix (a game's own Windows environment) per game (roadmap item P1.7; FR-PFX-01, FR-PFX-02, FR-PFX-03, FR-PFX-05). Depends on `CoreModels`, `PersistenceKit` and `RuntimeKit`.

## Types

| Type | Purpose |
|---|---|
| `PrefixManager` | Actor that finds, creates, updates and deletes prefixes under one root folder |
| `Prefix` | A prefix's record plus the folder to use as `WINEPREFIX` |
| `PrefixRecord` | What we remember about a prefix: owning game, runtime, the runtime version that created it and the one that last used it, creation date |
| `PrefixManager.DeletionRequest` | A single use confirmation token for deleting a prefix |
| `PrefixError` | Errors with plain English messages, conforming to `UserFacingError` |

## Layout

```
<root>/
└── <game id>/
    ├── prefix.json    # PrefixRecord, saved atomically with PersistenceKit
    └── wine/          # WINEPREFIX: everything Wine creates (drive_c, system.reg, …)
```

Wine's files live in their own `wine/` folder so our record never mixes with them. The game ID becomes the folder name only through `CoreModels.SafePathComponent`, so one game's prefix can never be inside, beside or above another's (FR-PFX-03).

## Behaviour

* **Create** makes the folder, asks the runtime to initialise it (`CompatibilityRuntime.initialisePrefix`), then saves the record. If anything fails, the half made folder is removed so a failed attempt leaves nothing behind; the original error is reported. Creating a second prefix for the same game is refused.
* **Ensure** returns the existing prefix or creates one, and refuses a prefix that belongs to a different runtime. The launch pipeline uses this.
* **Record use** updates the runtime version that last used the prefix (FR-PFX-02).
* **Delete** takes two steps (FR-PFX-05; `docs/ARCHITECTURE.md` section 4.3). `requestDeletion(of:)` returns a request naming the folder, for the interface to show as a warning. `delete(confirming:)` only works with a request this same manager issued and not yet used. A repeated call, a stale request or a request from another manager deletes nothing.

Not yet handled, planned for the launch pipeline (P1.8): stopping a running game's Wine processes before deleting its prefix.

## Tests

Unit tests use `FakeRuntime`. `RealPrefixTests` creates a real prefix when `RUNTIMEKIT_WINE` is set; on 2026-10-12 it passed with our own Wine build in about 14 seconds:

```bash
RUNTIMEKIT_WINE="$HOME/Wine/wine-11.0-dxmt-exports" swift test --package-path Packages/PrefixKit --filter RealPrefixTests
```
