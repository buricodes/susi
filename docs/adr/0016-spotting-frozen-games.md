# ADR 0016: Spotting frozen games and trying another setup

* **Status:** Accepted, to be reviewed by the maintainer
* **Date:** 2026 10 16
* **Deciders:** maintainer (buricodes), who approved step 2 of the plan to suit any game ("yes keep going")
* **Related requirements:** FR-LCH-03, FR-CMP-03, ADR 0012, ADR 0015

## Context

The Black Myth: Wukong benchmark froze on D3DMetal with a spinning cursor and about 3% processor use, and it took many manual changes to find a setup that worked (`docs/GAME_TESTS.md`). Inspection (ADR 0015) chooses a good first setup but cannot know everything. A beginner sees only a frozen window and does not know what to change.

Susi must never end a user's processes on a guess (a private game was once ended by a time based clean up), so detection may only suggest.

## Options considered

1. **Ask macOS whether the window is "not responding".** Only private interfaces give this, and Wine's windows are drawn by another process.
2. **Watch the processor time of the game's own processes** (those started from its folder), as `ps` reports it. A game that draws frames keeps the processor busy; a deadlocked one does not. A game that idles on purpose could look frozen.
3. **Watch the game's log for repeating errors.** Too specific to each failure.

## Decision

Option 2, only as a suggestion.

* `FreezeWatchdog` waits 45 seconds after the game starts, then calls the game frozen when it used less than 5% of one core over the last minute. It recovers by itself when the game becomes busy again.
* Game Details then shows Try Another Setup (also after a crash of a game Susi started). Pressing it remembers the current graphics choice as failed for this game, saves the next choice in the order `GameSetupAdvisor.backends` gives for the game, and restarts the game. For Steam games the choice is a per program setting on Steam's entry and Steam restarts too (ADR 0012).
* Nothing is stopped unless the user presses the button.

## Consequences

* Beginners get a one button way out of the most common failure we have seen.
* A game that really idles (a paused, minimised or turn based game) can be called frozen; the message only offers a choice, so the cost is a wrong hint.
* The working setup stays saved, but it is not yet shared with anyone; that is step 3 (learned profiles). A test record is still needed before any status changes (FR-CMP-03).
* On real Wine (2026-10-16, `RealFreezeTests`) an idle program is called frozen and a drawing one busy. Not yet seen on a real frozen game.
