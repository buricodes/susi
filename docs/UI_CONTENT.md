# What Susi Shows

A list of every screen in Susi and the information, actions and messages on it. It describes content only, not visual design: no colours, sizes or layout rules beyond what the structure needs. Use it as the brief for designing or reviewing the interface.

It reflects the app as built in `Packages/LibraryFeature/Sources/LibraryFeature/` and `App/Sources/`. Keep it in step when a screen changes.

## Structure at a glance

| Place | What it is |
|---|---|
| Main window | Three columns: sidebar, list, detail |
| Sidebar | Library, Runtimes, Diagnostics |
| Welcome | A sheet on first launch, and from Help, Welcome to Susi |
| Settings | The standard macOS Settings window (Susi, Settings…) |
| Sheets | Add Game, Set Up Steam, Set Up Rockstar Games Launcher, installation progress |
| Alerts | "Something went wrong" with a message, and confirmation dialogs for removing, restoring and repairing |

The main window is at least 900 by 560 points. When nothing is selected, the detail column shows "Nothing selected".

## Status words

Every game shows one status. The same words appear in the Library list, the game detail and Diagnostics.

| Status | When |
|---|---|
| Ready | Never started in this session |
| Starting… | Preparing the launch |
| Starting in Steam… | Asking Steam to start a Steam game |
| Setting up Windows environment… | Creating the game's Windows environment the first time |
| Updating Windows environment… | Wine updating an existing environment |
| Installing *component*… | Installing a Windows component such as the Visual C++ Runtime |
| Running | The game is open |
| Stopping… | Susi is closing the game |
| Backing up Windows environment… / Restoring Windows environment… | A backup or restore is in progress |
| Closed | The game quit normally |
| Closed with error code *n* | The game quit with an error code |
| Crashed | The game crashed |
| A program inside the game crashed | A helper program crashed but the game may have carried on |
| Stopped | The player pressed Stop |
| Not running | A Steam game or Steam closed |
| Could not start | The launch failed; a message and suggestions follow |

Each status has an icon: an empty circle when ready, an hourglass while starting or stopping, gears while setting up, a filled play circle while running, a stop circle when closed, a warning triangle after a crash or error code, and a stop sign when the game could not start.

## Library

The list of games.

**Each row shows**
* The game's icon, read from its Windows program; a game controller symbol when it has none
* The game's name
* Its status
* "Steam" when the game belongs to Steam
* A Play button, a Stop button while running, or a small spinner while busy

**Toolbar**
* Find Steam Games (when Steam is set up) or Set Up Steam (when it is not)
* Set Up Rockstar Games Launcher (until it is set up)
* Add Game (Command N)

**Banner** when no Wine is available: "Susi needs a Wine runtime to run games." with a Get Wine… button that opens Runtimes.

**Empty state**: "No games yet. Add a Windows game you already have installed."

## Game detail

Shown when a game is selected in the Library. The content differs for Steam games and for other games.

### Status section (all games)
* Status
* An explanation of how the last launch ended, when there is one
* When the game could not start: the error message and a list of suggestions
* Possible problems found in the last log, each with an optional suggestion
* Try another setup, when the game froze or crashed:
  * "This game seems frozen: it has hardly used the processor for a minute." or "A different graphics setup might stop this crash."
  * For Steam games: "Steam restarts too, because Steam only picks up a new setup when it starts."
  * A Try Another Setup button
* Play or Stop

### Game section for a Steam game
* Folder: where Steam installed it
* Steam app: the app number
* Detected: engine and graphics interfaces found in the game's files, for example "Unreal Engine, DirectX 12"; "Looking…" while checking; "Nothing recognised" when none are found
* Launch options: a text field, for example `-windowed`
* Show Performance Overlay: a switch, with a note that it shows the frame rate in games drawn with DXMT, D3DMetal or Vulkan, and that it applies when Susi starts Steam for this game
* A D3DMetal note when the game uses it: switch off frame generation in the game, and Unreal Engine games start with `-dx12`
* A note that Steam installs, updates and starts this game, and that it is removed by uninstalling it in Steam

### Game section for other games
* Program: the full path of the Windows program
* Detected (as above)
* Runtime: Default (with the default's name) or a specific Wine, each shown with its Wine version or "not working"
* Launch options
* Show Performance Overlay
* The D3DMetal note when relevant

### Graphics (other games)
* Default: DXMT (Metal), Wine's own (wined3d), and D3DMetal (DirectX 12) once D3DMetal is imported
* A list of programs with their own graphics choice, each with a Remove button
* A row to add one: program name, choice, Add
* A warning when no program with that name is in the game's folder
* Footer: "DXMT draws Direct3D 10 and 11 with Metal. Some programs, such as some game launchers, need Wine's own."

### Windows Components (other games)
* A switch for each component: Microsoft Visual C++ Runtime, .NET support (Wine Mono)
* Footer: components are downloaded from Microsoft, checked and installed the next time you play; only turn one on if the game asks for it

### What Worked (all games except Steam itself)
* Last good run: graphics choice, minutes played and date
* Before there is one: "Susi remembers a setup once the game runs 10 minutes without freezing and then closes normally."
* Share Setup…: saves a draft profile and test record as a zip; nothing is uploaded

### Windows Environment (other games)
* A list of backups by date and time, each with Restore…
* Back Up Now
* Repair…
* Footer: a backup keeps the game's Windows settings, not its files or saves
* These are disabled while the game is busy

### Bottom section (all games)
* Show Logs in Finder (after a launch)
* Show Saves in Finder
* Export Diagnostics…: saves a zip of redacted logs
* Remove from Library… (not for Steam games, disabled while the game is busy)

### Confirmations
* **Remove:** "Remove *game*?" with Remove from Library, Remove and Delete Its Windows Environment (when the environment belongs only to this game), and Cancel. The message says the game's files are not touched, or lists exactly which folder is deleted and that this cannot be undone.
* **Restore:** "Restore this backup?" with the backup date, and a note that later changes are lost but files and saves are not touched.
* **Repair:** "Repair this Windows environment?" with a note that nothing is deleted and when to try it.

## Add Game (sheet)

* Source: Already installed, or Run an installer
* Game program or Installer: a button to choose a `.exe` file
* Name
* A note when an installer turns out to be an installed game and Susi switched to Already installed
* A warning for 32 bit programs, which often crash or hang in Wine on macOS
* Cancel, and Add or Install (enabled once a file and a name are chosen)

## Installation progress (sheet)

Shown while installing a game, Steam or the Rockstar Games Launcher. The heading is the game's name. One stage at a time:

* Downloading the installer…
* Setting up a new Windows environment…
* Unpacking the installer's files. Large games can take a minute or two.
* The installer is running. Follow its steps in its own window.
* Choosing the program: "Which program starts the game?" with a list of candidates, or "No new program was found. Choose the game's program." Buttons: Choose Another…, Cancel and Remove, Add Game.
* Failed: the error message and Close

Busy stages have a spinner and Cancel Installation.

## Set Up Steam and Set Up Rockstar Games Launcher (sheets)

* What happens: Susi downloads the official Windows installer and installs it in its own Windows environment
* A privacy promise: you sign in in the client's own window, and Susi never sees, stores or fills in your login
* For Rockstar: games bought on Steam install their own launcher inside Steam instead
* Cancel and Set Up

## Runtimes

### List
* Wine: each Wine found, with its name and one of In use, Working or Not working
* When none are found: "No Wine found yet. Get one below, or add a folder that contains Wine in Settings."
* Get Wine: each Wine Susi offers, with name, Wine version and download size, and Installed or Download and Install from File…; progress while downloading or checking; an error when it fails
* A note that every runtime file is checked against a known fingerprint and installed only in Susi's own folder
* Toolbar: Refresh (Command Shift R)

### Detail
* The runtime's name and location
* When it works: Status Working, Wine version, architecture, DirectX 12 (D3DMetal, or "Import D3DMetal in Settings") for CrossOver based Wine, and either "Used for games: Yes" or Use This Runtime for Games
* When it does not: Status Not working, the error and suggestions
* This Mac: chip, macOS version, architecture

## Diagnostics

### List
* Games launched in this session, with name and status
* Empty state: "No launches yet. Logs appear here after you play a game."

### Detail
* Result: the status
* Problem type: Runtime missing, Settings problem, Missing Windows component, Known incompatibility, Crash or Unknown problem
* Show Logs in Finder and Export Diagnostics…
* Possible problems found in the log, with suggestions
* Program output: the last lines of the game's output
* Errors and Wine messages: the last lines of Wine's messages
* Logs are shown in a fixed width font and can be selected and copied

## Welcome (sheet)

* An introduction: Susi runs Windows games with Wine; three steps, only the first is needed
* 1. Wine: "Wine is ready." or the Get Wine list
* 2. DirectX 12 (optional): "Apple's D3DMetal is imported." or an explanation, Open Apple's Download Page and Import from Game Porting Toolkit…
* 3. Steam (optional): "Steam is set up." or Set Up Steam…
* Later (when Wine is still missing) or Start Playing

## Settings window

* Where to look for Wine: a list of folders with Remove, and Add Folder…; the footer explains that subfolders and Wine app bundles are searched
* DirectX 12: D3DMetal Imported or Not imported, Import from Game Porting Toolkit… or Import Again…, a spinner while importing, and an explanation of what D3DMetal is and that Susi keeps a copy only on this Mac

## Things Susi deliberately does not show

* No login fields for Steam, Rockstar or any store; players sign in only in the client's own window
* No "verified" badge from a game simply starting; compatibility status comes from reviewed test records (`docs/COMPATIBILITY.md`)
* No raw logs without redaction; exports go through the Redactor
