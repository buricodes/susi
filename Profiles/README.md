# Profiles

Reviewed, versioned game profiles in JSON. Profiles are data, never scripts. The format is defined in `docs/PROFILE_SCHEMA.md` and validated against the JSON Schema in `Schemas/`.

Every profile change needs review. Never mark a game as verified without a test record that follows `docs/TESTING.md`.

## Catalogue

| Profile | Matches | What it sets |
|---|---|---|
| `unigine-superposition.json` | `Superposition.exe` from Superposition 1.1 (SHA 256 `a006a3ab…`) | DXMT by default, Wine's own Direct3D for `launcher.exe`. Partially working |
| `people-watching.json` | `PeopleWatching.exe` from people watching v0.7 (SHA 256 `91a36fa1…`) | DXMT. Partially working (needs patch 0002 for the mouse) |
| `unigine-heaven.json` | `bin/Heaven.exe` from Heaven 4.0 (SHA 256 `20b0a083…`) | DXMT; launch options that start the benchmark directly at 1280 x 720, medium quality. Partially working (score 1044, 41 FPS average) |
| `unigine-valley.json` | `bin/Valley.exe` from Valley 1.0 (SHA 256 `e26acfd8…`) | The same for Valley, with sound off. Partially working (just under 40 FPS, drops; no sound) |

`make app` copies this folder into the app. When a game is added, the app fingerprints its program (SHA 256) and applies the graphics settings, Windows components and launch options of the profile whose `identifiers.executableSHA256` matches; Game Details then names the profile. Every file here must pass `ProfileValidator` (a ProfileKit test checks the whole folder). A status other than `untested` needs a test record in `test-records/<profile id>/`, which the validator checks (`docs/TESTING.md` section 2.3).

