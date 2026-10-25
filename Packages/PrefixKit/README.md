# PrefixKit

Creates and tracks one Wine prefix (a game's own Windows environment) per game (roadmap item P1.7; FR-PFX-01, FR-PFX-02, FR-PFX-03, FR-PFX-05), and backs up and restores its settings (P2.4; FR-PFX-04, US-07). Depends on `CoreModels`, `PersistenceKit` and `RuntimeKit`.

## Types

| Type | Purpose |
|---|---|
| `PrefixManager` | Actor that finds, creates, updates and deletes prefixes under one root folder |
| `Prefix` | A prefix's record plus the folder to use as `WINEPREFIX` |
| `PrefixRecord` | What we remember about a prefix: owning game, runtime, the runtime version that created it and the one that last used it, creation date |
| `PrefixManager.DeletionRequest` | A single use confirmation token for deleting a prefix |
| `PrefixBackup` | One backup of a prefix's settings: its name (a timestamp) and creation date |
| `PrefixManager.RestoreRequest` | A single use confirmation token for restoring a backup |
| `PrefixBackupStore` | Internal: writes, lists and restores backups inside one prefix folder |
| `PrefixError` | Errors with plain English messages, conforming to `UserFacingError` |

## Layout

```
<root>/
└── <game id>/
    ├── prefix.json    # PrefixRecord, saved atomically with PersistenceKit
    ├── wine/          # WINEPREFIX: everything Wine creates (drive_c, system.reg, …)
    └── backups/
        └── <timestamp>/
            ├── backup.json          # creation date
            └── <settings file>.lzfse
```

Wine's files live in their own `wine/` folder so our record never mixes with them. The game ID becomes the folder name only through `CoreModels.SafePathComponent`, so one game's prefix can never be inside, beside or above another's (FR-PFX-03).

## Behaviour

* **Create** makes the folder, asks the runtime to initialise it (`CompatibilityRuntime.initialisePrefix`), then saves the record. If anything fails, the half made folder is removed so a failed attempt leaves nothing behind; the original error is reported. Creating a second prefix for the same game is refused.
* **Ensure** returns the existing prefix or creates one, and refuses a prefix that belongs to a different runtime. The launch pipeline uses this.
* **Record use** updates the runtime version that last used the prefix (FR-PFX-02).
* **Delete** takes two steps (FR-PFX-05; `docs/ARCHITECTURE.md` section 4.3). `requestDeletion(of:)` returns a request naming the folder, for the interface to show as a warning. `delete(confirming:)` only works with a request this same manager issued and not yet used. A repeated call, a stale request or a request from another manager deletes nothing.

* **Back up** (`backUp(_:runtime:)`) stops the prefix's Wine processes, then copies the settings files the runtime names (`CompatibilityRuntime.configurationFileNames`; for Wine the three registry files, `.update-timestamp` and the list of programs with graphics exceptions), each compressed with LZFSE (Apple's `NSData` compression, no extra dependency). A backup is about 360 KB (the files are about 3.3 MB). It does not include `drive_c`, so game files and saves are never copied or overwritten. If any step fails, the half made backup folder is removed.
* **Why stop Wine first:** Wine keeps the registry in memory in `wineserver` and writes it to disk from time to time and on exit. Copying while it runs could miss recent changes, and a restored file would be overwritten when it exits. The interface only offers backup and restore when the game is not running, so stopping only ends left over processes.
* **List** (`backups(of:)`) returns backups newest first. Folders without a `backup.json` (an interrupted backup) are ignored.
* **Restore** takes two steps, like delete: `requestRestore(of:for:)` checks the backup exists for that game and returns a single use request; `restore(confirming:runtime:)` stops Wine, decompresses every file first, then replaces them atomically, so a damaged backup changes nothing. A restored `.update-timestamp` lets the normal update check bring an older backup up to date at the next launch.
* **Backups live inside the prefix folder,** so deleting the prefix deletes its backups too and none are left behind.

## Tests

Unit tests use `FakeRuntime`; `PrefixBackupTests` cover restoring, leaving other files alone, ordering, single use confirmations and another game's backup. `RealPrefixTests` creates a real prefix when `RUNTIMEKIT_WINE` is set, and checks that a real prefix's settings come back byte for byte after a backup and restore (passed 2026-10-14 with our own Wine build, about 15 seconds):

```bash
RUNTIMEKIT_WINE="$HOME/Wine/wine-11.0-dxmt-exports" swift test --package-path Packages/PrefixKit --filter RealPrefixTests
```

## Private user folders

`PrivateUserFolders.apply(in:)` replaces Wine's links from each prefix user's `Desktop`, `Documents`, `Downloads`, `Music`, `Pictures` and `Videos` to the Mac's folders with real folders inside the prefix, each holding a hidden `.susi-private` file so a prefix update does not turn it back into a link (ADR 0019). It removes only the link. `LaunchSupervisor` applies it after creating or updating a prefix, and `GameInstaller` before running an installer.

`GameSettingWorkarounds.apply(_:in:)` applies a profile's allowlisted workarounds (ADR 0022): each sets one reviewed value in one game settings file under every prefix user's private `Documents`. It changes only the text of the named XML element in an existing file, or writes a minimal file holding just that element when the game has none yet. It skips any `Documents` that is a link or lacks `.susi-private`, so it can never reach the Mac's own Documents. `AppModel` applies it before starting a catalogue game.

`WindowsUserFolder.location(in:)` gives a prefix's only Windows user folder (`drive_c/users/<name>`), or `drive_c/users` when there are several, for Show Saves in Finder.
