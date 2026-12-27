# ADR 0035: Adding a program inside the window

* **Status:** Accepted, to be reviewed by the maintainer
* **Date:** 2026 12 24
* **Deciders:** maintainer (buricodes), who approved the four screens before they were built
* **Related requirements:** FR-INS-01 to FR-INS-05, ADR 0031, ADR 0033

## Context

Add App was a dialog that asked whether the file was an installer before the user had chosen one, and asked for a name the file already contains.

## Decision

* Adding is a page with four steps: choose, check, install, ready. Setting up Steam, Epic Games and Rockstar keeps its dialog.
* For apps the first step is the Apps page itself, so adding is always in view and a file can be dropped there at any time. Games are added from the Developer page, where the first step is its own page.
* Susi reads the name and guesses whether the file is an installer. The guess is shown and one button corrects it, because it can be wrong.
* The first step lists the five newest `.exe` and `.msi` files directly inside Downloads. macOS asks the user for permission the first time. Without it there is no list, and choosing or dropping a file still works.
* Nothing in Downloads is run, moved or recorded until the user adds it.
* Cancelling removes the new environment and returns to the check step.
* An icon smaller than 128 pixels is shown on a pane of the drawn window instead of being stretched.

## Consequences

* No new dependency, download or network request.
* Susi reads file names, dates and program headers in Downloads, on this Mac only.
