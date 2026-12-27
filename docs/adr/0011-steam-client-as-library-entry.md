# ADR 0011: The Steam client is a library entry with its own prefix

* **Status:** Accepted
* **Date:** 2026 10 14
* **Deciders:** maintainer (buricodes), approved the P3.2 plan on 2026-10-14
* **Related requirements:** FR-STM-02, FR-STM-03, FR-STM-07, FR-PFX-06, SECURITY.md 2.7

## Context

Phase 3 runs the official Windows Steam client inside a prefix the app manages (PRD section 7.1). P3.1 showed that the client installs, updates and shows its sign in window with our Wine build and patch 0003, and that its first update can stall (`docs/FEASIBILITY.md` section 4). The app already installs programs into a new prefix (`GameInstaller`) and launches, stops, logs, diagnoses and backs up library entries.

## Options considered

1. **A separate Steam feature with its own prefix manager, launcher and screens.** Clear separation, but duplicates most of the launch pipeline.
2. **Steam as a library entry with a reserved identifier (`steam`) and its own prefix.** Reuses installing, launching, stopping, logs, Diagnostics, backups and runtime choice. Steam specific knowledge (installer address, silent install, client path, graphics, update watching) lives in one place, `LaunchKit.SteamClient` and `SteamUpdateWatchdog`.

For the installer:

1. **Pin the installer's SHA 256**, like the Visual C++ runtime. Valve replaces `SteamSetup.exe` without notice, so a pin would break setup regularly.
2. **Download over HTTPS from Valve's CDN host only, and record the hash** in the result. Steam then updates and verifies itself, which is Steam's normal mechanism (FR-STM-07).

## Decision

Option 2 for both. "Set Up Steam" downloads `https://cdn.fastly.steamstatic.com/client/installer/SteamSetup.exe` (host allowlist, HTTPS only), runs it with `/S` through `GameInstaller` in the prefix for `steam`, adds the library entry for `drive_c/Program Files (x86)/Steam/steam.exe` with Wine's own Direct3D (changed by ADR 0012: DXMT as the default, Wine's own for Steam's programs), and reserves `steam` so no game can take it. Games installed through Steam later live in the same prefix (FR-PFX-06).

While Steam runs, the app reads only the update progress lines of Steam's `logs/bootstrap_log.txt` and restarts Steam when the download has not moved for 90 seconds, at most three times. It never reads, copies or logs Steam's configuration, login or session files (`SECURITY.md` 2.7).

## Consequences

* Steam gets Play, Stop, logs, Diagnostics export, backups and a runtime choice with no new code paths. Backups of the Steam prefix may include Steam's registry settings; they stay on the Mac like every backup.
* Steam needs a runtime with patch 0003; with another runtime its window stays black. To do: warn when the chosen runtime lacks it.
* The installer is not pinned. If Valve's CDN host changes, setup fails with a clear download error until the allowlist is updated.
* Follow up: detect games installed through Steam and launch them from the library (P3.4, P3.5; done, ADR 0012).
