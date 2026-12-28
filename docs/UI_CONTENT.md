# What Susi Shows

The information Susi presents, the actions it offers and the messages it gives, grouped by topic. It says nothing about layout, placement, controls or visual design, so an interface can be designed from scratch around it.

It reflects the app as built in `Packages/LibraryFeature/Sources/LibraryFeature/` and `App/Sources/`. Keep it in step when the app changes.

## Areas

* Everywhere
* Games (the library)
* A single game
* Adding a game
* Installing a game or store client
* Setting up Steam, the Rockstar Games Launcher and the Epic Games Launcher
* Wine runtimes
* Diagnostics
* First run welcome
* Preferences
* General errors

## Game status

Every game has exactly one status at a time.

| Status | Meaning |
|---|---|
| Ready | Not started in this session |
| Starting… | Preparing the launch |
| Starting in Steam… | Asking Steam to start a Steam game |
| Setting up Windows environment… | Creating the game's Windows environment the first time |
| Updating Windows environment… | Wine updating an existing environment |
| Installing *component*… | Installing a Windows component, such as the Visual C++ Runtime |
| Running | The game is open |
| Stopping… | Susi is closing the game |
| Backing up Windows environment… | A backup is in progress |
| Restoring Windows environment… | A restore is in progress |
| Closed | The game quit normally |
| Closed with error code *n* | The game quit with an error code |
| Crashed | The game crashed |
| A program inside the game crashed | A helper program crashed; the game may have carried on |
| Stopped | The player stopped it |
| Not running | A Steam game or Steam closed |
| Could not start | The launch failed; a message and suggestions follow |

Statuses fall into five kinds: ready, busy (starting, stopping, setting up, backing up, restoring), running, ended normally, and ended badly (crash, error code, could not start). While a game is busy, actions that would change it are unavailable.

## Everywhere

* The current place: Games, a game's name, Wine Runtimes, Diagnostics or Preferences
* Buy me a coffee: opens the maintainer's support page in the browser, always at the bottom
* Games in progress: each busy or running game with its status, a way to open it and Stop
* A status line: what is in progress (or "Ready"), how many games there are, the default Wine and whether D3DMetal is imported
* Commands grouped as File (add a game, Steam, Rockstar Games Launcher, preferences), View (icons or list, Wine runtimes, diagnostics), Game (play or stop, logs, saves, diagnostics, remove, for the open game) and Help (welcome)

## Games

**Information for each game**
* Name
* Games Steam is downloading: percentage, amount done, time left, or that it is paused, finishing or waiting for the user to press Install in Steam; also in the sidebar
* Cover art: for Steam games, the art Steam already keeps on this Mac; otherwise the game's own icon and name on a coloured background
* Status
* Whether it belongs to Steam
* In the detailed view also: store (Steam or Other), graphics choice ("Set in Steam" for Steam games) and Wine ("Steam environment" for Steam games)

**Finding games**
* Search by part of the name
* Sort by name or by status (problems first, then busy, running, ended, ready)
* Show all games, Steam, other games, or games that need attention (the last launch ended badly), each with its count
* View as icons or as a detailed list
* How many games are shown out of the total

**Actions**
* Play a game
* Stop a running game
* Add a game
* Set up Steam, when it is not set up
* Look for newly installed Steam games, when Steam is set up
* Set up the Rockstar Games Launcher, when it is not set up
* Set up the Epic Games Launcher, when it is not set up

**Messages**
* No Wine available: "Susi needs a Wine runtime to run games.", with a way to get one
* No games: "No games yet. Add a Windows game you already have installed."
* Nothing matches: "No games match this filter." or "No games match “*text*” with this filter.", with a way to clear the filters

## A single game

### Status and problems (every game)
* Status
* How the last launch ended, when there is an explanation
* When it could not start: the error message and a list of suggestions
* Possible problems found in the last log, each with an optional suggestion
* After a freeze or crash, an offer to try another setup:
  * "This game seems frozen: it has hardly used the processor for a minute." or "A different graphics setup might stop this crash."
  * For Steam games: "Steam restarts too, because Steam only picks up a new setup when it starts."
* Actions: play, stop, try another setup

### Game information for a Steam game
* Install folder
* Steam app number
* Detected technology: engine and graphics interfaces found in the game's files, for example "Unreal Engine, DirectX 12"; "Looking…" while checking; "Nothing recognised" when none are found
* Launch options, editable, for example `-windowed`
* Performance overlay on or off; it shows the frame rate in games drawn with DXMT, D3DMetal or Vulkan, and applies when Susi starts Steam for this game
* D3DMetal advice when the game uses it: switch off frame generation in the game, and Unreal Engine games start with `-dx12`
* A note that Steam installs, updates and starts the game, and that it is removed by uninstalling it in Steam

### Game information for other games
* Path of the Windows program
* Detected technology (as above)
* Which Wine runs it: the default (named) or a specific Wine, each with its Wine version or "not working"
* Launch options, editable
* Performance overlay on or off
* D3DMetal advice when relevant

### Graphics (other games)
* Default graphics choice: DXMT (Metal), Wine's own (wined3d), and D3DMetal (DirectX 12) once D3DMetal is imported
* Programs with their own graphics choice, each removable
* Adding one: a program name and a choice
* Warning when no program with that name is in the game's folder
* Explanation: "DXMT draws Direct3D 10 and 11 with Metal. Some programs, such as some game launchers, need Wine's own."

### Windows components (other games)
* Each component on or off: Microsoft Visual C++ Runtime, .NET support (Wine Mono)
* Explanation: turned on components are downloaded from Microsoft or WineHQ, checked and installed the next time you play; only turn one on if the game asks for it

### What worked (every game except Steam itself)
* Last good run: graphics choice, minutes played and date
* Before there is one: "Susi remembers a setup once the game runs 10 minutes without freezing and then closes normally."
* Action: share setup, which saves a draft profile and test record as a zip; nothing is uploaded

### Windows environment (other games)
* Backups, each with its date and time
* Actions: restore a backup, back up now, repair
* Explanation: a backup keeps the game's Windows settings, not its files or saves

### Files (every game)
* Actions: show logs (after a launch), show saves, export diagnostics (a zip of redacted logs)
* Remove from the library (not for Steam games)

### Confirmations
* **Remove:** remove from the library only, or also delete its Windows environment (only when the environment belongs to this game alone). The message either says the game's files are not touched, or names the exact folder that will be deleted and says this cannot be undone.
* **Restore:** the backup's date, and that later changes are lost but files and saves are not touched.
* **Repair:** nothing is deleted; try it if the game stopped starting after an update or a crash.

## Adding a game

* Kind: already installed, or run an installer
* The Windows program (`.exe`) or installer
* Name
* Note when an installer turns out to be an installed game, so Susi adds it directly instead
* Warning for 32 bit programs, which often crash or hang in Wine on macOS
* Actions: cancel, add or install (available once a file and a name are chosen)

## Installing a game or store client

The name of what is being installed, then one stage at a time:

* Downloading the installer…
* Setting up a new Windows environment…
* Unpacking the installer's files. Large games can take a minute or two.
* The installer is running. Follow its steps in its own window.
* Choosing the program: "Which program starts the game?" with the candidates found, or "No new program was found. Choose the game's program."
* Failed: the error message

Actions: cancel the installation during busy stages; while choosing the program, pick a candidate, choose another file, or cancel and remove; close after a failure.

## Setting up Steam, the Rockstar Games Launcher and the Epic Games Launcher

* What happens: Susi downloads the official Windows installer and installs it in its own Windows environment
* Privacy promise: you sign in in the client's own window, and Susi never sees, stores or fills in your login
* For Rockstar: games bought on Steam install their own launcher inside Steam instead
* For Epic: games that use anti cheat, such as Fortnite, do not work
* Actions: cancel, set up

## Wine runtimes

### Available runtimes
* Each Wine found: name, and in use, working or not working
* None found: "No Wine found yet. Get one below, or add a folder that contains Wine in Settings."
* Action: refresh

### Runtimes Susi offers
* Each one: name, Wine version, download size, and whether it is installed
* Actions: download, or install from a file already downloaded
* Progress: downloading, then checking and installing; an error if it fails
* Note: every runtime file is checked against a known fingerprint and installed only in Susi's own folder

### One runtime
* Name and location
* When it works: Wine version, architecture, DirectX 12 support (D3DMetal, or a prompt to import it) for a Wine that supports it, and whether it is used for games
* Action: use this runtime for games
* When it does not work: the error and suggestions

### This Mac
* Chip
* macOS version
* Architecture

## Diagnostics

### Games launched this session
* Name and status of each
* None yet: "No launches yet. Logs appear here after you play a game."

### One launch
* Result (the status)
* Problem type: Runtime missing, Settings problem, Missing Windows component, Known incompatibility, Crash or Unknown problem
* Possible problems found in the log, with suggestions
* The last lines of the game's own output
* The last lines of Wine's errors and messages (selectable and copyable)
* Actions: show logs, export diagnostics

## First run welcome

Also available again later from Help.

* Introduction: Susi runs Windows games on this Mac with Wine; three steps, only the first is needed
* Step 1, Wine: ready, or the runtimes Susi offers
* Step 2, DirectX 12 (optional): D3DMetal imported, or an explanation with a link to Apple's download page and an import action
* Step 3, Steam (optional): set up, or a set up action
* Actions: later (when Wine is still missing) or start playing

## Preferences

* Folders where Susi looks for Wine; add and remove them; subfolders and Wine app bundles are searched too
* D3DMetal: imported or not imported; import from the Game Porting Toolkit, or import again; progress while importing
* Explanation: D3DMetal is Apple's DirectX 12 translation from the Game Porting Toolkit, downloaded from developer.apple.com with an Apple ID; Susi checks Apple's signature and keeps a copy only on this Mac

## General errors

* "Something went wrong" with a message, which the player dismisses

## What Susi never presents

* Login fields for Steam, Rockstar, Epic or any store
* A "verified" claim just because a game started; compatibility comes from reviewed test records (`docs/COMPATIBILITY.md`)
* Logs that have not been redacted
