# Steam client spike (roadmap item P0.5)

Answers one question: does the Windows Steam client install, start and reach its login screen in a given Wine build? Throwaway spike code (`docs/APPROACH.md` section 3.4).

## Rules

From `CLAUDE.md` golden rules 2 and 3 and `SECURITY.md`:

* Nobody logs in during this spike, automated or by hand.
* The script never reads, copies or stores any Steam credentials, session files or the maintainer's own Steam installation. Every run uses a brand new, empty Windows prefix in a temporary folder, deleted at the end.
* Only the official installer from Valve's CDN is used. It is downloaded fresh each run and never committed.

## Running it

```bash
Spikes/steam-client/run-steam.sh <path to wine binary> <route label>
```

Example with the WineHQ build:

```bash
Spikes/steam-client/run-steam.sh "$HOME/Wine/Wine Stable.app/Contents/Resources/wine/bin/wine" upstream-wine-11.0
```

Anything after the label is passed to Steam unchanged, for example settings for its built in browser:

```bash
Spikes/steam-client/run-steam.sh "$HOME/Wine/Wine Stable.app/Contents/Resources/wine/bin/wine" upstream-wine-11.0-cef-no-gpu -cef-disable-gpu -cef-disable-gpu-compositing
```

Set `STEAM_OBSERVE_SECONDS` to watch for a different time than the default 900 seconds. The summary records the arguments used. Process names are matched ignoring case, because Steam restarts itself as `Steam.exe` after its first update.

Watch the screen while it runs. Only a person can confirm whether the login window appeared and looked right.

## What it does

1. Downloads `SteamSetup.exe` from Valve and records its SHA 256. The installer changes over time, so the hash is recorded rather than pinned.
2. Creates a fresh Windows prefix (up to 5 minutes).
3. Runs the installer silently with `/S` (up to 10 minutes).
4. If `steam.exe` was installed, starts it and watches for the full 15 minutes (or `STEAM_OBSERVE_SECONDS`), even if the first Steam process exits: after downloading its update, Steam restarts itself as a new process. Every 30 seconds it prints whether Steam is still running and how many `steamwebhelper.exe` processes exist. `steamwebhelper.exe` is Steam's built in web browser, which draws the login screen and most of the interface, so its presence is a useful sign.
5. Stops all Wine processes, copies Steam's own `logs` folder into the output, and deletes the prefix.

Optional .NET and browser add ons for Wine are switched off (`WINEDLLOVERRIDES="mscoree,mshtml="`) for the same reason as in the runtime evaluation spike.

## Output

Each run writes to `output/<date and time>-<route label>/`, which Git ignores:

| File | Contents |
|---|---|
| `summary.md` | Wine version, installer hash and the result of each step |
| `prefix.*.log`, `installer.*.log`, `steam.*.log` | Wine output for each step |
| `steam-logs/` | Steam's own logs (bootstrap, web helper, connection) |

## Repeating Steam's first update

`repeat-first-update.sh <folder> <wine bin folder> <runs> [WINEDEBUG]` starts Steam from a fresh copy of `<folder>/snapshot` (a prefix where `SteamSetup.exe /S` has just finished, made by hand), watches for 60 seconds, and prints how far the update download got and any Wine crash line. Copies are APFS clones, so each run costs little disk space. Delete `<folder>/run*` afterwards. It uses `set -uo pipefail` without `-e` on purpose, so one failed run does not stop the rest.

## Results log

| Date | Route label | Wine version | Installer | steam.exe present | Web helper seen | Login window seen | Notes |
|---|---|---|---|---|---|---|---|
| 2026-10-12 | upstream-wine-11.0 | wine-11.0 | SHA 256 `7d365453…` | yes | yes, up to 6 processes | **Window created but black** | Two self updates (32 bit, then 64 bit client, about 570 MB). `webhelper.txt` shows `SP DesktopLoginWindow` titled "Sign in to" at 700 × 440, matching the black window the maintainer saw. Steam's browser disabled GPU acceleration by runtime detection |
| 2026-10-12 | upstream-wine-11.0-cef-no-gpu | wine-11.0 | SHA 256 `7d365453…` | yes | yes, up to 5 processes | **Not watched** | Run with `-cef-disable-gpu -cef-disable-gpu-compositing`; log confirms GPU compositing disabled and the "Sign in to" window created at 700 × 440. Whether it rendered is unknown. Repeat while watching |
| 2026-10-12 | upstream-wine-11.0-cef-no-gpu | wine-11.0 | SHA 256 `7d365453…` | yes | yes, 5 processes | **Window created but black**, seen by the maintainer | Repeat of the previous run while watching: the GPU settings make no difference |
| 2026-10-14 | own-wine-11.0-cef-in-process-gpu | wine-11.0 (own build, patches 0001 and 0002) | SHA 256 `7d365453…` | yes | no (update stalled) | n/a | Steam's 336 MB update stalled after 158 KB: an intermittent crash in our build (`virtual_setup_exception nested exception`, once `Unhandled page fault` at `7BF11139`) just as downloads start. Not seen with WineHQ 11.0 the same day. A later run in the same prefix finished the update |
| 2026-10-14 | (same prefix, by hand) | wine-11.0 own build | as above | yes | yes | **Black** | `-cef-in-process-gpu` is ignored by Steam: the web helper still starts a separate `--type=gpu-process`. Also black with WineHQ development 11.18 |
| 2026-10-14 | (same prefix, wrapper) | wine-11.0 own build | as above | yes | yes | **Sign in page shown** | Test wrapper around `steamwebhelper.exe` adding `--in-process-gpu`; seen by the maintainer. Nobody signed in |
| 2026-10-14 | (same prefix, patch 0003) | wine-11.0 own build plus patch 0003 | as above | yes | yes | **Sign in page shown** | Steam's files untouched; Wine adds the flag (`Spikes/wine-build/README.md`, patch 0003). Seen by the maintainer. Nobody signed in |
| 2026-10-14 | repeat-first-update.sh, 12 runs | wine-11.0 own build: with patch 0003 (8 runs, 4 with `+loaddll`) and with the original `kernelbase.dll` (4 runs) | as above | yes | n/a | n/a | **No crash in 12 runs**; each downloaded 110 to 175 MB in about 60 seconds. Earlier the same day 3 of 5 first updates crashed while downloads were slow (about 120 KB/s even on WineHQ 11.0). Likely an error path under slow or failing connections in Steam's 32 bit bootstrapper under WoW64; not proven. Patch 0003 is not involved |

