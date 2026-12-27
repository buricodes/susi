# ADR 0036: Showing Steam downloads

* **Status:** Accepted, to be reviewed by the maintainer
* **Date:** 2026 12 25
* **Deciders:** maintainer (buricodes), who approved the design before it was built
* **Related requirements:** ADR 0012, ADR 0033

## Context

A game downloading in Steam looked the same in Susi as one that was never started. Steam's manifest stays at zero during a download, and the size on disk is misleading because Steam reserves the space first. Install also seemed to do nothing when Steam was closed: Steam received the request about five seconds before its window was ready.

## Decision

* Susi reads the end of Steam's own `logs/content_log.txt` while Steam runs, and once more when it closes. Nothing is written and no request is sent.
* Steam writes the exact amount when a download starts or resumes, and the speed about once a minute. Susi adds up the speeds in between and takes Steam's exact amount at the next start. A running download never shows 100 %.
* Only games with a manifest in Steam's library are shown. A paused update of an installed game is not shown, because the game can still be played.
* Install starts Steam, waits until its console log says the main window is ready (at most 20 seconds, then it asks anyway) and only then opens `steam://install`. The user still answers Steam's question in Steam.
* Pausing and resuming stay in Steam.

## Consequences

* Replayed against the maintainer's log, the amount was within 0.2 points of Steam's at every pause of two large downloads, and within about 4 points over a whole small one.
* The log format is not documented by Valve. If it changes, downloads stop appearing and nothing else breaks.
* Epic Games downloads are not covered.
