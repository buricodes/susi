# ADR 0028: Store libraries, a Developer shelf and popular games to get

* **Status:** Accepted, to be reviewed by the maintainer
* **Date:** 2026 11 29
* **Deciders:** maintainer (buricodes), who approved touching Steam for both on 2026 11 29
* **Related requirements:** FR-APP-02, ADR 0012, ADR 0023, ADR 0027, `SECURITY.md`
* **Amends:** ADR 0027, whose popular games section was left out

## Context

Susi should feel like a game library, not a form for adding programs: the maintainer's aim is that people sign in to their store inside Susi and their games are simply there. Susi already finds games Steam has installed (ADR 0012), but not games the user bought and has not installed, and a new user sees an empty page. The maintainer's design also has a "Popular games to get" section.

Steam keeps the list of games an account owns in an encrypted licence cache, and its public profile pages now ask for a Steam sign in before listing games. Susi must never handle store credentials (golden rule 3), so neither can be used.

## Decision

* **Games in the Steam library.** While Steam runs signed in inside Susi, it caches each library game's artwork in `appcache/librarycache/<app id>` and the app's name and type in `appcache/appinfo.vdf`. `SteamLibrary.ownedGames(in:)` lists the app ids with a cache folder whose type is "game", minus Steam's own tools, with names checked like installed games' names. `SteamAppInfo` reads only the name and type from `appinfo.vdf` (both binary formats Steam has used, files up to 256 MB, every length checked). The Library shows those not installed among the user's other games, in the same grid, filters and search, marked "Not installed", with an Install button that asks Steam to install them (`steam://install/<id>`). Susi reads the cache again when Steam starts or stops and every 30 seconds while it runs, so new purchases appear once Steam has loaded its library.
* **Games in the Epic library.** The Epic Games Launcher caches the account's catalogue in `ProgramData/Epic/EpicGamesLauncher/Data/Catalog/catcache.bin` (base 64 JSON) and lists installed games in `ProgramData/Epic/UnrealEngineLauncher/LauncherInstalled.dat`. `EpicLibrary` lists catalogue items in the "games" category that are not add-ons and have a Windows release, with their tall cover from `cdn1.epicgames.com`; ids must be plain letters, digits, `-` and `_`. Play and Install hand `com.epicgames.launcher://apps/<namespace>%3A<item>%3A<app>?action=launch` or `action=install` to the launcher (`EpicController`), starting it first when it is not running. Susi does not follow an Epic game's process yet, so its card shows Installed or Not installed rather than Running.
* **Game details.** A Steam game's page opens with what Steam saved for the most recently used account: `userdata/<account>/config/librarycache/<app id>.json` (achievements, developers, publishers, description) and `localconfig.vdf` (play time, last played). Achievement pictures load from Steam's public image server. The settings and technical details follow below. Epic games have no page yet.
* **Shelves.** The Library shows only store games: installed Steam games, Steam and Epic games not installed and installed Epic games, with filters All, Steam, Epic Games and Needs attention. The launchers themselves open from their rows under Stores in the sidebar. Everything added by hand moves to a Developer page with Add Game, since the aim is that people never add games by hand.
* **Hero.** The large panel is a slideshow that moves every 7 seconds and stops while the pointer is over it: the game to jump back into first, then up to five popular games with Get on Steam and Find on Epic. The popular grid below shows the rest.
* **Popular games.** A short list Susi ships (`PopularGames`): Steam app id, name, genre, a one line description in our own words, whether it is free and whether it is on the Epic Games Store. Games the user already has are left out. Covers load at run time from Steam's public image server (`shared.fastly.steamstatic.com`) through an ephemeral session with no cookies; no cover art is bundled. Steam opens its store page in the Steam client when Steam is set up, otherwise in the browser; Epic's store search opens in the browser. Every card says "Not tried with Susi yet". Preferences can turn the section off.

## Consequences

* The Library shows bought games and suggestions without the user typing paths, and nothing about the user leaves the Mac: the image requests carry only public app ids.
* Owned games appear only after Steam has run signed in inside Susi; games bought elsewhere since then appear once Steam loads its library again. Family shared and free games the account has played can appear too, because Steam caches them the same way.
* `appinfo.vdf` is an undocumented format; if Steam changes it, the list is simply empty rather than wrong.
* Popular games is a fixed list that needs a release to change. Revisit with a reviewed, compatibility based list once community test records exist.
