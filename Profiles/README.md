# Profiles

Reviewed, versioned game profiles in JSON. Profiles are data, never scripts. The format is defined in `docs/PROFILE_SCHEMA.md` and validated against the JSON Schema in `Schemas/`.

Every profile change needs review. Never mark a game as verified without a test record that follows `docs/TESTING.md`.

Empty during Phase 0.

## Catalogue

| Profile | Matches | What it sets |
|---|---|---|
| `unigine-superposition.json` | `Superposition.exe` from Superposition 1.1 (SHA 256 `a006a3ab…`) | DXMT by default, Wine's own Direct3D for `launcher.exe` |

`make app` copies this folder into the app. When a game is added, the app fingerprints its program (SHA 256) and applies the graphics settings of the profile whose `identifiers.executableSHA256` matches; Game Details then names the profile. Every file here must pass `ProfileValidator` (a ProfileKit test checks the whole folder). Statuses stay `untested` until formal test records exist (roadmap item P2.9).

