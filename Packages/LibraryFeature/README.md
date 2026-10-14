# LibraryFeature

The app's screens and the logic behind them (roadmap item P1.9; FR-APP-02 to FR-APP-06). Depends on every kit.

## Screens

| Screen | What it shows |
|---|---|
| Library | Each game with its name, its state as text and an icon, and Play or Stop. Add Game is in the toolbar (⌘N) |
| Add Game | Either choose an already installed `.exe`, or run an installer: a new Windows environment is created, the installer runs in it with a Cancel button, and the installed program is found automatically (or chosen from a list, or picked by hand starting in the environment's `C:` drive). Every entry is checked by `ProfileValidator` before it is added (FR-INS-01 to FR-INS-05). Choosing an already installed game in installer mode switches to Already installed with a note, and 32 bit programs get a warning |
| Game Details | State, failure message and suggestions, program path, **Runtime** (Default, meaning the runtime chosen in Runtimes, or one specific runtime for this game; a chosen runtime that is missing or broken stops the launch with a clear error instead of quietly using another, FR-RT-05), launch options, **Graphics** (default backend, DXMT or Wine's own, plus per program exceptions such as `launcher.exe`), logs in Finder, Export Diagnostics… (saves a zip and shows it in Finder; nothing is uploaded, FR-DIAG-05), problems found in the last launch's log, **Windows Components** (Microsoft Visual C++ Runtime switch; a catalogue profile's `dependencies` turn it on automatically; installed at the next launch), **Windows Environment** (Back Up Now, list of backups, Restore… with confirmation), Remove from Library |
| Runtimes | Every Wine installation found, by a readable name, with its health; selecting one shows its location, version, architecture, suggested fixes and a button to use it for games, plus this Mac's chip, macOS version and architecture |
| Set Up Steam | Library toolbar button, shown until Steam is set up: explains that Susi never sees the Steam login, then downloads Valve's installer, installs Steam silently and adds the **Steam** entry (ADR 0011). While Steam runs, its first update is watched and Steam is restarted if the download stalls |
| Diagnostics | Games that have been launched, the last outcome and problem type, possible problems found in the log with suggestions, Export Diagnostics…, and the last 200 lines of output and errors |
| Settings | Folders to search for Wine (the macOS Settings window, ⌘,) |

## Logic

| Type | Purpose |
|---|---|
| `AppModel` | `@MainActor @Observable` model for every screen, split by concern: `AppModel.swift` (library and settings), `AppModel+Launching.swift` and `AppModel+Installing.swift`. Slow work (health checks, prefixes, launches, log reading) runs in the kits' actors or detached tasks, so the interface never blocks (FR-APP-06) |
| `AppEnvironment` | Where state, prefixes, logs and runtimes live: `~/Library/Application Support/<bundle id>/` |
| `LibraryEntry`, `LibraryDocument` | The user's games, saved with `PersistenceKit` as `State/library.json`. Graphics settings are optional fields, so libraries saved before they existed still load and use DXMT |
| `AppSettings` | Runtime search folders and the preferred runtime, saved as `State/settings.json` (FR-APP-04) |
| `UserProfileBuilder` | Turns a game name into a profile identifier, and a library entry into a profile that is validated before use |
| `GameActivity` | Ready, setting up or updating the Windows environment, starting, running, stopping, closed, crashed, stopped or could not start, each with distinct text and an icon (FR-APP-03, NFR-ACC-02). Finished states can carry a plain English explanation |
| `LogTail` | Reads the end of a log file off the main thread |
| `RuntimeNaming` | Readable runtime names: the folder name, or the app name for Wine inside an app bundle |

## Behaviour worth knowing

* **Catalogue profiles.** When a game is added, its program is fingerprinted off the main thread; if a catalogue profile (`Profiles/`, bundled into the app) matches, its graphics settings are applied and remembered as `catalogueProfileID`.
* **Profiles for added games** use `existingFolder`, the executable's own folder as the game folder, the DXMT graphics backend and status `untested`. They are rebuilt and validated on every launch, so a hand edited `library.json` cannot bypass validation.
* **Choosing a runtime.** Play uses the preferred runtime if it is healthy, otherwise the first healthy one found. Phase 0 left several experimental Wine copies in `~/Wine`, so choosing the one you want on the Runtimes screen matters.
* **Installed games live inside their prefix**, so deleting the Windows environment also deletes the game; the confirmation dialog says so.
* **Abandoning an install** at the program choice step deletes the new environment too.
* **Removing a game** asks `PrefixManager` for a deletion request first; the confirmation dialog shows the folder that would be deleted, and only that request can delete it.
* **Launch options** are split on spaces, so a single option containing a space is not yet possible.

## Not yet done

* A String Catalog for localisation (`docs/ARCHITECTURE.md` section 4.1): strings are UK English literals for now.
* A full VoiceOver and keyboard review (NFR-ACC-01): controls use labelled buttons and `Label`s, and Add Game, Refresh and Play have keyboard shortcuts, but no audit has been done.

## Tests

`AppModelTests` use a temporary support folder: adding, saving and reloading games, launch options, settings and the preferred runtime, removal, and a launch with no runtime failing cleanly. Launching itself is tested in `LaunchKit`.
