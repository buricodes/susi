# Profiles

Reviewed, versioned game profiles in JSON. Profiles are data, never scripts. The format is defined in `docs/PROFILE_SCHEMA.md` and validated against the JSON Schema in `Schemas/`.

Every profile change needs review. Never mark a game as verified without a test record that follows `docs/TESTING.md`.

## Catalogue

| Profile | Matches | What it sets |
|---|---|---|
| `unigine-superposition.json` | `Superposition.exe` from Superposition 1.1 (SHA 256 `a006a3ab…`) | DXMT by default, Wine's own Direct3D for `launcher.exe`. Partially working |
| `people-watching.json` | `PeopleWatching.exe` from people watching v0.7 (SHA 256 `91a36fa1…`) | DXMT. Partially working (needs patch 0002 for the mouse) |
| `unigine-heaven.json` | `bin/Heaven.exe` from Heaven 4.0 (SHA 256 `20b0a083…`) | DXMT; launch options that start the benchmark directly at 1280 x 720, medium quality. Partially working (score 1044, 41 FPS average) |
| `black-myth-wukong-benchmark.json` | Steam app 3132990, or `b1/Binaries/Win64/b1-Win64-Shipping.exe` (SHA 256 `24ab4a0f…`) | DXMT with Direct3D 12 off; Wine Mono. Partially working: full benchmark at 60 FPS average, Low, 900 x 1600 |
| `freedoom-gzdoom.json` | `gzdoom.exe` from GZDoom 4.14.2 for Windows (SHA 256 `ec706c2e…`), with Freedoom 0.13.0's `freedoom2.wad` beside it | Launch options that start Freedoom Phase 2 with GZDoom's Vulkan renderer. Untested by a player yet; ran a level on Vulkan in a check (G2) |
| `supermarket-together.json` | Steam app 2709570, or `Supermarket Together.exe` (SHA 256 `7cfc69b4…`) | DXMT (Steam's default). Partially working, through Steam |
| `grand-theft-auto-v.json` | Nothing by itself: its launch option reaches `PlayGTAV.exe` whichever store starts it (ADR 0029) | `-nobattleye`, Rockstar's own option for story mode; the graphics that worked on 2026-11-07. Untested as a profile |
| `unigine-valley.json` | `bin/Valley.exe` from Valley 1.0 (SHA 256 `e26acfd8…`) | The same for Valley, with sound off. Partially working (just under 40 FPS, drops; no sound) |

`make app` copies this folder into the app. Steam games are matched by `identifiers.steamAppId` instead, and only their launch options are used (ADR 0012). When a game is added, the app fingerprints its program (SHA 256) and applies the graphics settings, Windows components and launch options of the profile whose `identifiers.executableSHA256` matches; Game Details then names the profile. Every file here must pass `ProfileValidator` (a ProfileKit test checks the whole folder). A status other than `untested` needs a test record in `test-records/<profile id>/`, which the validator checks (`docs/TESTING.md` section 2.3).

