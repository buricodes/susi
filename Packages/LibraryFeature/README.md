# LibraryFeature

The app's screens and the logic behind them (roadmap item P1.9; FR-APP-02 to FR-APP-06). Depends on every kit.

## Screens

| Screen | What it shows |
|---|---|
| Library | Each game with its name, its state as text and an icon, and Play or Stop. Add Game is in the toolbar (⌘N) |
| Add Game | Choose an existing `.exe` and a name. The entry is checked by the same `ProfileValidator` as any profile before it is added |
| Game Details | State, failure message and suggestions, program path, launch options, logs in Finder, Remove from Library |
| Runtimes | Every Wine installation found, by a readable name, with its health; selecting one shows its location, version, architecture, suggested fixes and a button to use it for games, plus this Mac's chip, macOS version and architecture |
| Diagnostics | Games that have been launched, the last outcome and problem type, and the last 200 lines of output and errors |
| Settings | Folders to search for Wine (the macOS Settings window, ⌘,) |

## Logic

| Type | Purpose |
|---|---|
| `AppModel` | `@MainActor @Observable` model for every screen. Slow work (health checks, prefixes, launches, log reading) runs in the kits' actors or detached tasks, so the interface never blocks (FR-APP-06) |
| `AppEnvironment` | Where state, prefixes, logs and runtimes live: `~/Library/Application Support/<bundle id>/` |
| `LibraryEntry`, `LibraryDocument` | The user's games, saved with `PersistenceKit` as `State/library.json` |
| `AppSettings` | Runtime search folders and the preferred runtime, saved as `State/settings.json` (FR-APP-04) |
| `UserProfileBuilder` | Turns a game name into a profile identifier, and a library entry into a profile that is validated before use |
| `GameActivity` | Ready, starting, running, stopping, closed, crashed, stopped or could not start, each with distinct text and an icon (FR-APP-03, NFR-ACC-02) |
| `LogTail` | Reads the end of a log file off the main thread |
| `RuntimeNaming` | Readable runtime names: the folder name, or the app name for Wine inside an app bundle |

## Behaviour worth knowing

* **Profiles for added games** use `existingFolder`, the executable's own folder as the game folder, the DXMT graphics backend and status `untested`. They are rebuilt and validated on every launch, so a hand edited `library.json` cannot bypass validation.
* **Choosing a runtime.** Play uses the preferred runtime if it is healthy, otherwise the first healthy one found. Phase 0 left several experimental Wine copies in `~/Wine`, so choosing the one you want on the Runtimes screen matters.
* **Removing a game** asks `PrefixManager` for a deletion request first; the confirmation dialog shows the folder that would be deleted, and only that request can delete it.
* **Launch options** are split on spaces, so a single option containing a space is not yet possible.

## Not yet done

* A String Catalog for localisation (`docs/ARCHITECTURE.md` section 4.1): strings are UK English literals for now.
* A full VoiceOver and keyboard review (NFR-ACC-01): controls use labelled buttons and `Label`s, and Add Game, Refresh and Play have keyboard shortcuts, but no audit has been done.
* An app icon.
* **Prefix updates look like running.** Seen in the first hands on test (2026-10-12): switching runtimes makes Wine update the game's prefix on the next launch, with a slow progress window, while the app already shows Running. The app should detect this and show "Updating Windows environment…".
* **Mono and Gecko prompts at launch.** `WINEDLLOVERRIDES=mscoree,mshtml=` is only set when a prefix is created, so a prefix update during launch can ask to install Wine Mono or Gecko. Launches should merge the same overrides with the profile's own.
* **Exit code 3** means a component aborted (for example DXMT on a Wine build without patch 0001). The app could explain this instead of showing only the code.

## Tests

`AppModelTests` use a temporary support folder: adding, saving and reloading games, launch options, settings and the preferred runtime, removal, and a launch with no runtime failing cleanly. Launching itself is tested in `LaunchKit`.
