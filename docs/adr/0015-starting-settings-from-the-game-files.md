# ADR 0015: Starting settings from the game's own files

* **Status:** Accepted, to be reviewed by the maintainer
* **Date:** 2026 10 16
* **Deciders:** maintainer (buricodes), who asked that any game should be playable and approved "a game inspector with smart defaults" as the first step
* **Related requirements:** FR-PRF-01, FR-CMP-03, ADR 0004, ADR 0008, ADR 0012, ADR 0014, `SECURITY.md`

## Context

Getting the Black Myth: Wukong benchmark to run took many tries of graphics choices by hand (`docs/GAME_TESTS.md`). Catalogue profiles only help games someone has already tested, and the maintainer wants Susi to suit any game the technology can run, not a fixed list. Most of what decides the right first settings is visible in the game's files without running anything: which graphics libraries the program imports, its engine, and which Microsoft runtimes it needs.

Game files are untrusted input. Reading them must never run them, must stay bounded on huge or damaged files, and must not need any new dependency.

## Options considered

1. **Keep DXMT for everything and leave the rest to the user.** Simple, but DirectX 12 only, DirectX 9 and Vulkan games fail on the first try and beginners do not know what to change.
2. **Inspect the program's import table and engine files, and choose starting settings from that.** Small, local, no network, no execution. Can be wrong for games that pick their graphics at run time.
3. **Look games up in an online database.** Needs a service, sends what the user owns to it, and does not exist yet.

## Decision

Option 2.

* `PEImports` reads the import and delayed import tables of the program (and of `UnityPlayer.dll` for Unity games) with seeks, never loading the file, with fixed limits on entries and name length and every offset checked.
* `GameInspector` adds the engine and whether the game ships its own Visual C++ libraries; for Unreal, a `D3D12` folder near the program means DirectX 12, and Unreal's real program (`…-Shipping.exe`) is preferred over its launcher.
* `GameSetupAdvisor` chooses: DXMT whenever the game can use DirectX 11 (the best tested path, and Wukong's working setup), D3DMetal for DirectX 12 only games when the user has imported it, otherwise Wine's own; Visual C++ 2015 to 2022 and Wine Mono when imported and not shipped.
* The choices are limited to what the game's runtime supports (its chosen runtime, else the preferred one): D3DMetal only on a CrossOver based runtime with D3DMetal imported, DXMT only when the runtime has it.
* A catalogue profile always wins. Advice is only a starting point: it is applied when a game is added, or to Steam's entry when a Steam game is first found, and never replaces a choice already made.
* Game Details shows what was detected, so the user can see why a setting was chosen.
* Added 2026-10-16: Unreal Engine games whose program is on D3DMetal are started with `-dx12` unless the user chose a graphics option, because such games may keep Direct3D 12 off in their own settings (the Wukong benchmark did). This is an engine rule, not a rule for one game.

## Consequences

* Most games start with a sensible setup instead of DXMT for everything. Advice never changes a game's status: an advised game stays Untested until tested (`docs/TESTING.md`).
* Games that load graphics libraries by name at run time, or offer several interfaces, can be detected wrongly; the user can still change the setting. Spotting a frozen game and offering Try Another Setup (ADR 0016) covers what inspection cannot know.
* D3DMetal is still unproven with real DirectX 12 games (ADR 0014), so DirectX 12 only games may need the user's help for now.
* Revisit when shared, learned profiles exist (step 3), which should take priority over inspection.
