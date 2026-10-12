# Game tests (Phase 2)

Candidates and results for the first gaming MVP (`docs/ROADMAP.md` Phase 2). The protocol is `docs/TESTING.md` section 2.1; formal JSON test records under `test-records/` come with roadmap item P2.9, so results are recorded here until then.

Rules for candidates (`docs/LICENSING.md`, `CLAUDE.md` golden rule 2):

* Free from the developer's official site, or bought by the maintainer. Never a copy of someone else's purchase.
* No anti cheat, no store launcher (Epic, Ubisoft, EA) and no DRM, until those phases.
* Direct3D 9 to 11 (ADR 0008). Direct3D 12 only titles are out of scope for now.

## Candidates (P2.1)

| Title | Source | Graphics | Kind | Status |
|---|---|---|---|---|
| Unigine Superposition (free edition) | Unigine, official site | Direct3D 11, OpenGL | Benchmark, installer | Downloaded 2026-10-13, not yet tested |
| Unigine Heaven 4.0 | Unigine, official site | Direct3D 9, Direct3D 11, OpenGL | Benchmark, installer | Suggested |
| Unigine Valley 1.0 | Unigine, official site | Direct3D 9, Direct3D 11, OpenGL | Benchmark, installer | Suggested |
| Small free Unity games (2 or 3) | itch.io, developers' pages | Usually Direct3D 11 | Games, zip | To be chosen |
| Older freeware game | Official site | Direct3D 9 | Game | To be chosen |

## Checklist per title

Adapted from `docs/TESTING.md` section 2.1. Benchmarks have no saves, so steps 5 and 6 become "run the benchmark scene to the end".

1. Configuration: Mac, macOS, runtime and version, graphics backend, title version, source and file hash.
2. Fresh Windows environment created by the app.
3. Installed or added through the app.
4. Launched from the app; time to first menu or scene.
5. Played or benchmark run for a defined period.
6. Relaunched (and save loaded, for games).
7. Input, audio, windowed and full screen, switching apps, clean exit.
8. Performance observations (frame rate if shown, stutter).
9. Redacted logs kept from the app's Logs folder.

## Results

None yet.
