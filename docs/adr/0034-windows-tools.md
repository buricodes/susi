# ADR 0034: Windows tools for each environment

* **Status:** Accepted, to be reviewed by the maintainer
* **Date:** 2026 12 24
* **Deciders:** maintainer (buricodes), who asked for useful missing features and left the choice open
* **Related requirements:** FR-LCH-07, ADR 0011, ADR 0019

## Context

When a program hangs inside Windows, a controller is not seen, or a setting has to change, users needed a terminal. Wine already ships small tools for this.

## Decision

* `WindowsTool` is a fixed list: Task Manager, Wine Settings, Uninstall Programs and Game Controllers. There is no box for typing a command, and profiles cannot add tools (golden rules 5 and 6).
* A tool opens through Wine's `start.exe`, so the request ends at once and the tool lives on its own.
* It opens only in an environment that exists and matches the runtime chosen for the game, and that Wine does not need to update first. Otherwise Susi asks the user to start the game once.
* The tools are on the page of every program with its own environment, and on the Steam and Epic pages for the games those stores hold.

## Consequences

* No new dependency, download or network request.
* Wine Settings can break an environment. Back Up and Repair are in the next group on the same page.
* Tools may stay open after a game ends; they close like any window.
