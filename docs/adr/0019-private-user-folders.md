# ADR 0019: Each Windows environment has its own private user folders

* **Status:** Accepted
* **Date:** 2026 10 17
* **Deciders:** maintainer (buricodes), who chose private folders when asked on 2026-10-17
* **Related requirements:** FR-PFX-01, FR-PRV-01, `SECURITY.md`

## Context

Wine links a prefix's `Desktop`, `Documents`, `Downloads`, `Music`, `Pictures` and `Videos` to the Mac's own folders. Every Windows program Susi ran could therefore write into the user's real Documents (the Rockstar Games Launcher created `~/Documents/Rockstar Games`), its saves were left behind when a game was removed and missing from prefix backups, and on 2026-10-17 a pending macOS privacy prompt about Documents froze the launcher until the maintainer answered it.

## Options considered

1. **Keep Wine's links.** Saves are easy to find in Finder; everything above stays.
2. **Private folders inside each prefix.** Tidy, backed up with the prefix, no privacy prompts.
3. **Private folders plus moving existing game folders out of the Mac's Documents.** Would mean guessing which of the user's files belong to games.

## Decision

Option 2. `PrivateUserFolders.apply(in:)` replaces each of those links, for every Windows user in the prefix except `Public`, with a real folder holding a hidden `.susi-private` file (Wine replaces an empty folder with a link again during a prefix update). It runs after a prefix is created or updated for a launch and before an installer runs, so existing prefixes change at their next launch. Only the link is removed; nothing the link pointed to is touched.

## Consequences

* Game files already written to the Mac's folders stay there and are no longer seen by the game. On the maintainer's Mac that is `~/Documents/Rockstar Games` and `~/Documents/My Games`.
* Saves are found under the prefix (`drive_c/users/<name>`); Game Details has Show Saves in Finder, which opens that folder (or `drive_c/users` when a prefix has several Windows users, as Steam's does after a runtime change).
* This is tidiness and a smaller exposure, not a sandbox: Wine still shows the whole Mac disk as drive `Z:`, which Susi uses to run games kept elsewhere.
* Checked on real Wine (2026-10-17): after `wineboot -u` the folders stayed private and a file written to `%USERPROFILE%\Documents` went to the private folder.
