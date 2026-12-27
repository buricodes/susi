# ADR 0020: D3DMetal for individual programs

* **Status:** Accepted, to be reviewed by the maintainer
* **Date:** 2026 10 25
* **Deciders:** maintainer (buricodes), who asked to continue making Red Dead Redemption 2 work in Susi after playing it in CrossOver
* **Related requirements:** FR-RT-01, ADR 0012, ADR 0014, `docs/GAME_TESTS.md`

## Context

D3DMetal is reached by putting its folder before Wine's own (`WINEDLLPATH_PREPEND`, patch 0004). That setting is inherited by every program a launch starts, so in a launch that uses D3DMetal at all, "Wine's own" cannot be honoured and Susi gave those programs DXMT instead (ADR 0014). The Rockstar Games Launcher fails on DXMT and on D3DMetal; it needs Wine's own. Its sign in page (Social Club) only appears in CrossOver, where Social Club has D3DMetal and the launcher Wine's own (2026-10-20). Steam games needed Steam restarts to switch modes for the same reason.

## Options considered

1. **Keep one mode per launch** and restart Steam to switch. Cannot give the launcher and Social Club different graphics.
2. **D3DMetal per program in our Wine patch:** the prepend applies only to programs named in a list, decided when each process learns its name.
3. **Rely on CrossOver's own mechanism** (an exported `prepend_dll_path`, CW Hack 24067). Its caller is in CrossOver's closed parts, not in the published source.

## Decision

Option 2. Patch 0004 reads `WINEDLLPATH_PREPEND_PROGRAMS`; when it is set, the prepend folders are added only for listed programs, right after Wine sets the program name for load order and before any library loads. It applies to WineHQ and CrossOver sources alike. Runtimes built with it carry `share/susi/d3dmetal-per-program`. On such a runtime, when the default backend is not D3DMetal, Susi lists the programs set to D3DMetal in the prefix's `.susi-d3dmetal` file and passes them; everything else keeps its own setting. Other runtimes keep the old behaviour.

## Consequences

* Tested 2026-10-25 on a clone of `wine-cx26.3-vulkan` with only the rebuilt `ntdll.so`: in one launch, `SocialClubHelper.exe`'s graphics process loaded `D3DMetal.framework` while `Launcher.exe` kept `wined3d`.
* Social Club still chose its separate GPU process with GPU compositing off, so its sign in window stays invisible in Susi; CrossOver's launcher uses Wine's own with the Vulkan renderer, which fails at start in Susi's runtime. That is the next lead.
* The runtime must be rebuilt (and repacked, with a new SHA 256 in `runtimes.json`) for users to get this; until then Susi behaves as before.
* Steam's D3DMetal session restarts (ADR 0014) become unnecessary on such a runtime; simplifying them is a follow up.
