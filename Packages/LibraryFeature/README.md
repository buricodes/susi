# LibraryFeature

The app's screens and the logic behind them (roadmap item P1.9; FR-APP-02 to FR-APP-06). Depends on every kit.

## Screens

| Screen | What it shows |
|---|---|
| Library | One installed game at a time (`LibraryHighlights.hero`): its picture with the character stepping out of the frame, a panel in the game's colours with Play and Game Page, two screenshots, and arrows and dots to change game; it moves on by itself every 6 seconds. Below it, "Ready to install" (one wide and three tall cards, with arrows), then every store game as wide cards, 24 at a time, or as a list, with All, Steam and Epic buttons and sorting. Search sits in a notch at the top left of the picture and lists up to five matches. Last, "Popular games to get" from `PopularGames`, which Preferences can hide (ADR 0028). The sidebar shows the sections, the stores with their Set Up buttons and the games in progress (ADR 0033) |
| Apps | Always opens with the drawn window, Choose File… (⌘N) and room to drop a file (`AddProgramHero`), then a card per app in its icon's own colours with Open, when it was last opened or its size, and search, then the Windows programs in Downloads (`AppsPage`, `AppCard`) |
| Add App, Add Game | A page inside the window with four steps (`AddProgramPage`, ADR 0035); for apps the first step is the Apps page itself. **Choose:** a file from the file picker, one dropped anywhere on the window, or one of the five newest Windows programs in Downloads. **Check:** the name Susi read from the file, its size, the Wine it will use, and whether it is an installer or the program itself, which one button corrects. **Install:** a new Windows environment, the installer's own window and a Cancel button that removes everything and returns to Check; if several programs were installed, the user picks one. **Ready:** the program's own page. Every entry is checked by `ProfileValidator` before it is added (FR-INS-01 to FR-INS-05), and 32 bit programs added without an installer get a warning |
| App page | The app's own icon, colours, Open, when it was last opened, its size on this Mac and its Wine, then Windows tools and files (`AppHero`, `AppFacts`) |
| Developer | Programs added by hand, with Add Game (⌘N), search, icons or list (ADR 0028) |
| Installed | The game page of one installed game, with the installed games as small covers along the top to switch between |
| Game Details | The game's art across the top with its logo, description, state, main button and screenshots. Epic games and Steam games that are not installed have a short page with their store, state and a way to the store's settings (`StoreItemDetails`, ADR 0033). For Steam games, a strip with play time, last played, achievements, Steam reviews, Metacritic and release date; an **About this game** card (description, genre, developer, publisher, series, controller, languages, features) and an **Achievements** card (progress, recently unlocked, still to get), read from Steam's saved copy on this Mac; then, under "Settings and technical details": state, failure message and suggestions, program path, **Detected** (engine and graphics interfaces `GameInspector` found, for Steam games too), **Runtime** (Default, meaning the runtime chosen in Runtimes, or one specific runtime for this game; a chosen runtime that is missing or broken stops the launch with a clear error instead of quietly using another, FR-RT-05), launch options, **Graphics** (default backend, DXMT, Wine's own or, once D3DMetal is imported, D3DMetal (DirectX 12), plus per program exceptions such as `launcher.exe`; a typed name that matches no `.exe` in the game's folder gets a warning), logs in Finder, Show Saves in Finder (the Windows user folder of the game's environment, or of Steam's for Steam games, where saves live now that each environment has private folders), Export Diagnostics… (saves a zip and shows it in Finder; nothing is uploaded, FR-DIAG-05), problems found in the last launch's log, **Windows Components** (Microsoft Visual C++ Runtime switch; a catalogue profile's `dependencies` turn it on automatically; installed at the next launch), **Windows Environment** (Back Up Now, list of backups, Restore… with confirmation, Repair… which runs Wine's prefix update again and makes the user folders private, deleting nothing), **What Worked** (last good run and Share Setup…, for Steam games too), Remove from Library |
| Runtimes | Every Wine installation found, one row each with its health; a row opens underneath to show its location, version, architecture, suggested fixes and Use for Games. Then the runtimes Susi offers, and this Mac's chip, macOS version and architecture |
| Steam game details | For a game installed through Steam: its folder, Steam app id and launch options (passed to the game by Steam), and a note that Steam installs, updates and starts it. No runtime, graphics, components, backups or Remove: Steam's own settings and prefix apply, and uninstalling in Steam removes it |
| Set Up Steam | Sidebar Set Up button, shown until Steam is set up (the Epic Games Launcher and the Rockstar Games Launcher work the same way): explains that Susi never sees the Steam login, then downloads Valve's installer, installs Steam silently and adds the **Steam** entry (ADR 0011). While Steam runs, its first update is watched and Steam is restarted if the download stalls, also after Steam restarts itself between downloads, and never while a Steam game runs |
| Diagnostics | Games that have been launched, the last outcome and problem type, possible problems found in the log with suggestions, Export Diagnostics…, and the last 200 lines of output and errors |
| Settings | Folders to search for Wine (the macOS Settings window, ⌘,), and DirectX 12: import D3DMetal from Apple's Game Porting Toolkit disk image (ADR 0014) |

## Welcome

The first time Susi opens (`AppSettings.hasSeenWelcome` not set), a welcome sheet shows three steps with their state: Get Wine (the Get Wine section, required), DirectX 12 (Apple's download page and the toolkit import, optional) and Steam (Set Up Steam, optional). Help, Welcome to Susi opens it again.

## Logic

| Type | Purpose |
|---|---|
| `AppModel` | `@MainActor @Observable` model for every screen, split by concern: `AppModel.swift` (library and settings), `AppModel+Launching.swift`, `AppModel+Installing.swift`, `AppModel+Adding.swift` (reading a chosen file, Downloads and an app's size), `AppModel+Steam.swift` (setting up Steam), `AppModel+GameSetup.swift` (starting settings from `GameSetupAdvisor`), `AppModel+Freezes.swift` (spotting frozen games and Try Another Setup), `AppModel+Sharing.swift` (good runs and Share Setup) and `AppModel+SteamGames.swift` (finding, playing and following Steam games, quitting Steam). Slow work (health checks, prefixes, launches, log reading) runs in the kits' actors or detached tasks, so the interface never blocks (FR-APP-06) |
| `AppEnvironment` | Where state, prefixes, logs and runtimes live: `~/Library/Application Support/<bundle id>/` |
| `LibraryEntry`, `LibraryDocument` | The user's games, saved with `PersistenceKit` as `State/library.json`. Graphics settings are optional fields, so libraries saved before they existed still load and use DXMT |
| `AppSettings` | Runtime search folders and the preferred runtime, saved as `State/settings.json` (FR-APP-04) |
| `PopularGames` | The suggestions shown under "Popular games to get": Steam app id, name, genre, our own one line description, free or not, on Epic or not; leaves out games the user has and pages four at a time (ADR 0028) |
| `LibraryHighlights` | Chooses the games the Library opens with (running games, then games that need attention, busy games and the latest good run) and the ones under "Ready to install" |
| `CharacterCutout`, `CharacterOutline`, `HeroPlacement` | Separate the character from a game's art on this Mac, decide whether it may step out of the frame, and place the picture so the head stays whole (ADR 0033) |
| `ArrivingPicture`, `LoadingGlass`, `SweepingLight` | What shows while a picture loads: see-through glass with one band of light that crosses the whole window at once (still while scrolling or with Reduce Motion), then the picture fades in. A picture that cannot be loaded leaves still glass with the name or the program's icon, and is tried again after a minute |
| `SteamTwins` | A fixed list pairing Epic titles with the Steam app id whose art and store text they borrow (ADR 0033) |
| `UserProfileBuilder` | Turns a game name into a profile identifier, and a library entry into a profile that is validated before use |
| `SteamGameEntries` | Keeps the library's Steam games in step with what Steam has installed: new games are added (with a matching catalogue profile's launch options), found games keep their identifier and launch options, uninstalled games are removed unless running; `advised` adds a new game's advice to the Steam entry |
| `StoreDownload`, `DownloadsSection`, `SidebarDownload` | A game being installed or updated by Steam: opening Steam, waiting for the user's answer, or the download itself, with the words, bar and button shown in the library, the sidebar and on its card (ADR 0036) |
| `SupportLink` | "Buy me a coffee" at the bottom of the sidebar. Opens the maintainer's page in the browser; nothing is sent until it is clicked. The sidebar above it scrolls when it is too tall |
| `GameActivity` | Ready, setting up or updating the Windows environment, starting, starting in Steam, running, stopping, closed, not running, crashed, stopped or could not start, each with distinct text and an icon (FR-APP-03, NFR-ACC-02). Finished states can carry a plain English explanation |
| `LogTail` | Reads the end of a log file off the main thread |
| `RuntimeNaming` | Readable runtime names: the folder name, or the app name for Wine inside an app bundle |

## Behaviour worth knowing

* **Catalogue profiles.** When a game is added, its program is fingerprinted off the main thread; if a catalogue profile (`Profiles/`, bundled into the app) matches, its graphics settings are applied and remembered as `catalogueProfileID`. Otherwise the program is inspected off the main thread (ADR 0015) and `GameSetupAdvisor`'s graphics choice and Windows components become its starting settings, which the user can change as usual.
* **Frozen games and Try Another Setup** (ADR 0016). Store clients (Steam, the Rockstar Games Launcher and the Epic Games Launcher) are not watched, because an idle launcher is normal. While a game runs, its processes (those started from its folder) are checked every 5 seconds with `FreezeWatchdog`. When it looks frozen, or a game Susi started has crashed, Game Details offers Try Another Setup: the current graphics choice is remembered as failed (`failedBackends`), the next choice from `GameSetupAdvisor.nextBackend` is saved, and the game is stopped and started again. For a Steam game the choice goes into Steam's entry and Steam is quit and started again too, because Steam only picks up graphics settings when it starts. When every choice has been tried Susi says so and the next press starts from the first. Nothing is ever stopped without the button being pressed, and a choice that works simply stays.
* **Good runs and Share Setup** (ADR 0017). A run that lasts 10 minutes or more, never looked frozen and ended cleanly (closed with code 0, stopped by the user, or a Steam game closing, where Susi cannot tell a crash from a normal close) is remembered as the game's `goodRun`: the graphics choice, minutes and date. Share Setup… saves a zip with `Profiles/<id>.json` (a draft profile, always `untested`, checked with `ProfileValidator`) and `test-records/<id>/<date>.json` (a draft test record: Susi fills in the Mac, runtime, graphics and program fingerprint, and marks only `configuration` passed, plus `launch` when there was a good run; every other step is left `notRun` with a "Fill in" note), and a README. Everything is passed through the `Redactor`, and nothing is uploaded.
* **D3DMetal games.** When a game's program is set to D3DMetal, Susi adds `-dx12` for Unreal Engine games when it starts them (Play in Susi only; Steam's own Play ignores Susi's options), and Game Details says to switch off frame generation in the game's settings, which made D3DMetal freeze in the Wukong benchmark (`docs/GAME_TESTS.md`).
* **Getting Wine** (ADR 0018). The Runtimes screen has a Get Wine section listing the runtimes in the app's `Runtimes/runtimes.json`: Download (when the entry has an address) or Install from File…, both checked against the pinned SHA 256 and installed into Susi's `Runtimes` folder. The first runtime installed when none works becomes the one used for games. While no working runtime exists, the Library shows a banner with Get Wine….
* **Programs that hand over.** When the program Susi started ends but programs started from the same game folder are still running (a launcher that starts the game and quits, or the Rockstar Games Launcher restarting itself to update), Susi keeps the game as Running and follows those programs every 2 seconds; Stop then ends every process in that game's own Windows environment. Programs started by bare name cannot be followed, because their command line has no folder. Matching is by path, not by Windows environment (Wine hides a started program's environment from macOS), so the same `C:\…` folder running in two environments at once, such as the standalone Rockstar launcher and the one inside Steam's environment, can be confused.
* **Steam with or without D3DMetal.** D3DMetal first is one setting for the whole Steam session, inherited by every program Steam starts, and in such a session programs on Wine's own get DXMT (ADR 0014). So Steam starts without D3DMetal (D3DMetal choices become DXMT for that session) unless Play in Susi starts a game whose program is on D3DMetal. If Steam is already running in the other mode, Susi quits it and starts it again in the right one, unless another Steam game is running: then it says which game to close first instead of ending it. Steam's own Play button cannot do this.
* **Performance overlay.** Game Details has Show Performance Overlay; the games it is on for are kept in `AppSettings.performanceOverlayGames`, and their launches get `MTL_HUD_ENABLED=1`, Apple's Metal overlay (frame rate and frame time) for anything drawn with DXMT, D3DMetal or MoltenVK. For a Steam game it is set when Susi starts Steam for that game, so Steam's window shows it too.
* **Advice for Steam games.** Steam games run inside Steam's entry (ADR 0012), so for each newly found Steam game the advice goes there (from its catalogue profile when there is one, including the profile's per program exceptions such as the Rockstar launcher's, otherwise from inspection): a per program graphics choice when it differs from Steam's default (DXMT), never replacing a choice already made, and any missing Windows components. A program name a profile cannot hold, or more than 16 exceptions, is skipped.
* **Profiles for added games** use `existingFolder`, the executable's own folder as the game folder, the DXMT graphics backend and status `untested`. They are rebuilt and validated on every launch, so a hand edited `library.json` cannot bypass validation.
* **Choosing a runtime.** Play uses the preferred runtime if it is healthy, otherwise the first healthy one found. Phase 0 left several experimental Wine copies in `~/Wine`, so choosing the one you want on the Runtimes screen matters.
* **Installed games live inside their prefix**, so deleting the Windows environment also deletes the game; the confirmation dialog says so.
* **Abandoning an install** at the program choice step deletes the new environment too.
* **Removing a game** asks `PrefixManager` for a deletion request first; the confirmation dialog shows the folder that would be deleted, and only that request can delete it.
* **Steam games** (ADR 0012) are found when the app starts, when Steam stops and with Find Steam Games. Play asks Steam to start the game: if Steam is not running, Steam is started with the request; if it is, the request is handed to it. The game shows as running while a process from its folder runs, and Stop ends only the game. Steam's own Stop asks Steam to quit and ends its processes only if it has not quit after 30 seconds.
* **Steam after Susi restarts.** If Steam or a Steam game is already running when the app starts, it shows as running and Stop works, even though Susi did not start it this time. The same happens when Steam restarts itself after an update.
* **Launch options** are split on spaces, so a single option containing a space is not yet possible.

## Not yet done

* A String Catalog for localisation (`docs/ARCHITECTURE.md` section 4.1): strings are UK English literals for now.
* A full VoiceOver and keyboard review (NFR-ACC-01): controls use labelled buttons and `Label`s, and Add Game, Refresh and Play have keyboard shortcuts, but no audit has been done.

## Tests

`AppModelTests` use a temporary support folder: adding, saving and reloading games, launch options, settings and the preferred runtime, removal, and a launch with no runtime failing cleanly. Launching itself is tested in `LaunchKit`. `SteamGameEntriesTests` cover keeping Steam games in step and adding advice to Steam's entry. `SetupSharingTests` check that shared setups are valid, untested and laid out as in the repository. `RealRuntimeInstallTests` installs a packed runtime into a fresh support folder through the model and runs the Direct3D 11 triangle with it:

```bash
LIBRARYFEATURE_RUNTIME_ARCHIVE=/path/to/wine-cx26.3-r2.tar.xz swift test --package-path Packages/LibraryFeature --filter RealRuntimeInstallTests
```

On 2026-10-17 it passed in about 53 seconds with the 85 MB archive of `wine-cx26.3-vulkan`, and again on 2026-10-25 with `wine-cx26.3-r2`.

`RealFirstRunTests` does what a new user does, in an empty temporary support folder: it downloads the published runtime, sets up Steam and Epic from their official installers, opens them and checks that they stay open and that Steam, after its own updates, shows its sign in page. Nobody signs in. It downloads about 1.5 GB, so it only runs when asked, and no Windows program should be open in Susi meanwhile:

```bash
RUNTIMEKIT_DOWNLOADS=1 swift test --package-path Packages/LibraryFeature --filter RealFirstRunTests
```

`RealSteamGameTests` uses the real Steam prefix (through a link from a temporary support folder): Find Steam Games, Play until the game runs, Stop, then a restarted model sees Steam still running and quits it:

```bash
RUNTIMEKIT_WINE="$HOME/Wine/wine-11.0-dxmt-exports" \
LIBRARYFEATURE_STEAM_PREFIXES="$HOME/Library/Application Support/dev.susi.app/Prefixes" \
LAUNCHKIT_STEAM_APP_ID=2709570 swift test --package-path Packages/LibraryFeature --filter RealSteamGameTests
```

On 2026-10-15 it passed in about 28 seconds with Supermarket Together, and the game ran with Direct3D 11 on DXMT.
