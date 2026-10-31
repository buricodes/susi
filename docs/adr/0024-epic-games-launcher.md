# ADR 0024: The Epic Games Launcher as a store client

* **Status:** Accepted, to be reviewed
* **Date:** 2026 10 31
* **Deciders:** maintainer (buricodes), asked for Epic support and approved touching a new store on 2026-10-31
* **Related requirements:** SECURITY.md 2.7, ADR 0011

## Context

The maintainer wants games from the Epic Games Store, including a friend's account, to run through Susi. ADR 0011 made Steam a library entry with its own prefix, set up from the official installer, and the Rockstar Games Launcher followed the same pattern (`ClientSetup`). A trial on 2026-10-31 with `wine-cx26.3-r2` in a throwaway prefix showed that Epic's official installer, a Windows Installer package of about 250 MB, installs silently with `/qn` in about 25 seconds, that the launcher updates itself on first start (with some download timeouts it retried on its own) and reaches its sign in page.

## Options considered

1. **A third `ClientSetup`, like Steam and Rockstar.** Reuses installing, launching, stopping, logs, Diagnostics, backups and runtime choice.
2. **An open source Epic client (such as Legendary) driven by Susi.** Would let Susi list Epic games directly, but adds a dependency and would mean handling Epic sign in tokens, which `SECURITY.md` forbids.

## Decision

Option 1. "Set Up Epic Games Launcher" downloads `EpicGamesLauncherInstaller.msi` from Epic's launcher service host (allowlisted, HTTPS only, not pinned, because Epic replaces it with every launcher release), runs it with `/qn` in the prefix for `epic-games-launcher` on a CrossOver based runtime when one is healthy, and adds the entry for `drive_c/Program Files/Epic Games/Launcher/Portal/Binaries/Win64/EpicGamesLauncher.exe`. Games default to DXMT; the launcher and its web helper use Wine's own Direct3D, like Steam's programs. The entry asks for Wine Mono (`ClientSetup.components`), because Epic Online Services, which the launcher needs before it installs any game, is installed by a .NET based installer; without Mono that installer fails silently and the launcher shows error II-E1007 (seen 2026-11-01). The user signs in in Epic's own window; Susi never sees, stores or fills in the login.

## Consequences

* Epic's host answers with a redirect to its download CDN; the allowlist checks the first address, as for every client, and the download is over HTTPS throughout.
* Epic games are started from the launcher, not yet from Susi's library: Susi does not read Epic's game manifests. Follow up: find installed Epic games the way Steam games are found (ADR 0012), reading only the game list, never sign in data.
* Games with anti cheat that refuses Wine (such as Fortnite) do not work, and Susi will not try to get around it.
* The launcher's window draws correctly and signing in works (maintainer, 2026-11-01).
* Every install failed with DP-06: the launcher waits for a reply file from its folder preparation helper through Windows folder change notifications, which Wine's server only supports through Linux `inotify`. Runtimes are now built with libinotify-kqueue (MIT), as CrossOver's own Wine is (`Spikes/wine-build/README.md`); a small test program saw the notification on `wine-cx26.3-r3` and timed out on `wine-cx26.3-r2`. Running the launcher as administrator did not help.
* Follow up: when the launcher restarts itself after updating, Susi loses track of it and shows it as stopped while it runs.
