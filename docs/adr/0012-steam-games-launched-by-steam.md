# ADR 0012: Steam games are found in Steam's manifests and started by Steam

* **Status:** Accepted, to be reviewed by the maintainer
* **Date:** 2026 10 15
* **Deciders:** maintainer (buricodes) approved doing P3.4 and P3.5 on 2026-10-14 and 2026-10-15; the details below were chosen while building them, from tests on the maintainer's Mac
* **Related requirements:** FR-STM-05, FR-STM-06, FR-STM-07, SECURITY.md 2.7

## Context

After P3.3 the maintainer installed a free game (Supermarket Together, 64 bit Unity) through Steam in Susi. Three things showed up:

* It failed with Wine's own Direct3D (wined3d), which Steam's prefix used for Steam's sake ("failed to create device"), and worked with DXMT once a per program override was typed in by hand. The first attempt had the wrong name (`Together.exe`).
* Closing Steam's window or pressing ⌘Q only hides Steam; it keeps running.
* After Susi restarted, it no longer knew Steam was running.

Games installed through Steam must keep Steam's ownership checks, updates and cloud saves (FR-STM-07), and Susi must not read Steam's configuration, login or session files.

## Options considered

How to find the games:

1. **Read `steamapps/libraryfolders.vdf` and each `appmanifest_<id>.acf`**, keeping only the app id, the name and the install folder. These are plain text files Steam writes for every installed app.
2. Ask Steam over its local interfaces. Needs Steam running and touches session state.

How to start them:

1. **Ask Steam: `steam.exe -applaunch <id> <launch options>`.** Steam checks ownership, updates and syncs as usual and starts the game. If Steam is not running, Steam is started with these arguments; if it is running, a short second `steam.exe` hands the request over and exits.
2. Run the game's program directly. Bypasses Steam's own launch path; many games then restart through Steam or fail.

How to know the game is running:

1. **Look for processes whose command line starts in the game's folder** (`ps -x`, only the user's own processes). Wine shows a Windows program's command line with its Windows path, for example `C:\Program Files (x86)\Steam\steamapps\common\Supermarket Together\Supermarket Together.exe`.
2. Read Steam's registry values for running apps. That is Steam's state, which we keep out of.

Graphics:

1. Keep wined3d as the prefix default and add a per program override for every Steam game's programs. Needs every program name, and games started from Steam's own window would miss them.
2. **Make DXMT the prefix default and keep Steam's own programs (`steam.exe`, `steamwebhelper.exe`) on wined3d** with per program overrides.

## Decision

Option 1 in each case, and option 2 for graphics.

* `LaunchKit.SteamLibrary` reads the manifests (files over 1 MB are skipped), accepts only libraries on `C:` inside the prefix, install folders that are a single safe folder name and stay inside `steamapps/common` after resolving links, positive app ids and names without control characters. Steam's own tools (Steamworks Common Redistributables) and folders without a Windows program are left out. Nothing from these files is logged.
* `LaunchKit.SteamController` sends `-applaunch` and `-shutdown` to Steam only after Steam is ready (its web helper is running): a request sent while Steam was still starting started a second copy of Steam in a test. It finds a game's processes by its folder, and stops a game with SIGTERM, then SIGKILL after 10 seconds, without touching Steam.
* The library lists each installed Steam game as an entry with its Steam app id, kept in step with the manifests at start up, when Steam stops and on Find Steam Games. A catalogue profile with the same `identifiers.steamAppId` is associated with it, and its launch options are used.
* Stop on Steam sends `-shutdown` and waits 30 seconds before ending every process in the prefix. Susi follows a Steam that runs without a Susi session (after Susi restarts, or when Steam restarts itself), so Stop works there too.

Checked on 2026-10-15: with DXMT as the default, Steam's programs still used Wine's own Direct3D (their log shows the same wined3d messages as before) and Steam started (still signed in from before) and launched games; Supermarket Together started with Direct3D 11 level 11.1 on DXMT with no per game setting. That Steam's window still looks right was not checked by eye yet; the maintainer confirms it at the next start.

## Consequences

* Steam games need no per game graphics settings; the Steam entry's Graphics section shows the two Steam overrides, and removing them would likely break Steam's window.
* Steam games use Steam's runtime and prefix; their details page has no runtime, graphics, components or backup settings, and they cannot be removed from Susi (uninstalling in Steam removes them).
* Susi only knows a game is running by its folder. A game that starts programs outside its folder (a separate launcher installed elsewhere) is not followed. Games started from Steam's own window show as running in Susi only after Susi restarts.
* A per game backend for Steam games (for example a game that needs wined3d) is not possible yet; it would be a per program override on the Steam entry. To do when a game needs it.
* Libraries on other drives (`D:` and so on) are ignored until someone needs them.
