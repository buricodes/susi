# ADR 0017: Remembering good runs and sharing setups as drafts

* **Status:** Accepted, to be reviewed by the maintainer
* **Date:** 2026 10 16
* **Deciders:** maintainer (buricodes), who approved step 3 of the plan to suit any game (learning from runs, sharing later) and asked to keep going
* **Related requirements:** FR-CMP-03, FR-CMP-05, FR-CMP-06, FR-PRV-01, ADR 0004, ADR 0015, ADR 0016, `docs/TESTING.md`

## Context

Inspection (ADR 0015) and Try Another Setup (ADR 0016) help one Mac find a working setup. To suit any game, what one tester learns should reach the catalogue so the next person starts from it. But a status may only change after review and reproduction (FR-CMP-03, FR-CMP-06), Susi has no server, and making anything public needs the maintainer's yes.

## Options considered

1. **Upload working setups automatically.** Needs a service, sends what the user plays, and would skip review.
2. **Write catalogue profiles with a status straight away.** Breaks golden rule 1: a run that did not freeze is not a verified game.
3. **Remember good runs locally and export a draft profile and test record** in the repository's layout, for the tester to complete and send through the normal review.

## Decision

Option 3.

* A run of 10 minutes or more that never looked frozen and ended cleanly is saved as the game's last good run (graphics choice, minutes, date) and shown in Game Details under What Worked.
* Share Setup… writes a zip: `Profiles/<id>.json` (status always `untested`, validated before writing), `test-records/<id>/<date>.json` and a README. Susi fills in only what it measured: the Mac, the runtime, the graphics choice and the program's SHA 256. It passes `configuration`, and `launch` only after a good run; every other step stays `notRun` with a "Fill in" note.
* The files go through the `Redactor`, and nothing is uploaded.

## Consequences

* Testers can contribute a setup in minutes, in the exact form the catalogue checks expect.
* A Steam game's minutes include time it might have sat idle, and Susi cannot tell a Steam game's crash from a normal close, so the note says only "without freezing".
* The README and `CONTRIBUTING.md` will need a "send a setup" section once the repository is public (Phase 4, maintainer's decision).
* Steam games share the components advised from inspection, because Steam's entry holds the components of every Steam game.
