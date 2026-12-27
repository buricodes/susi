# ADR 0030: DLSS for one game at a time

* **Status:** Accepted, to be reviewed
* **Date:** 2026 12 24
* **Deciders:** maintainer (buricodes), who left the placement and default of the switch to the implementer on 2026-12-24
* **Related requirements:** ADR 0003, ADR 0014, ADR 0020

## Context

D3DMetal can turn a game's DLSS calls into Apple's MetalFX. Apple's readme (evaluation environment 3.0) asks for two more libraries, `nvapi64` and `nvngx` (shipped as `nvngx-on-metalfx`), and `D3DM_ENABLE_METALFX=1`, on macOS 26 or later. Susi left these libraries out, because `nvapi64` crashed Steam's web helper (ADR 0014).

## Options considered

1. **One switch for all games.** Simple, but Steam's and the launchers' own programs would get the libraries too.
2. **One switch per game**, giving the libraries only to that game's programs.

## Decision

Option 2, off by default.

* The importer keeps the two libraries in their own folder, `D3DMetal/dlss`. A toolkit without them still imports; an import made before this change has to be repeated to use DLSS.
* "Allow DLSS" is on the game's page, under Game information, because Steam games have no graphics section of their own. It appears only on macOS 26 or later, for a game whose folder has `nvngx_dlss*.dll` and a program that uses D3DMetal. Store clients never show it, although their folder holds their games.
* For a launch with DLSS, Wine's settings turn both libraries off for every program and on for the programs in that game's folder that use D3DMetal. The `dlss` folder and `D3DM_ENABLE_METALFX` are added to that launch only.
* If Steam is open with a different set of DLSS programs, Play restarts it, as it already does for D3DMetal (ADR 0014).

## Consequences

* Checked on 2026-12-24 with `wine-cx26.3-r2` and `wine-cx26.3-r5`: an allowed program loaded both libraries and saw an NVIDIA graphics card (vendor `10de`); another D3DMetal program in the same session loaded neither and saw the usual one (`1002`). The same day Red Dead Redemption 2, started by Steam on `wine-cx26.3-r2`, loaded both libraries and MetalFX, while Steam's own programs loaded neither. It ran in the story at about 48 to 50 frames per second at 2560x1080 with DLSS on. This was a short look, not a verification, and was not compared with DLSS off.
* Games on DXMT get no DLSS. DXMT 0.80 has its own version, but its setting covers every program in a session, so it needs a Wine patch first.
* Games installed by the Epic Games Launcher have no page in Susi yet, so they have no switch.
