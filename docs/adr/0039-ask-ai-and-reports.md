# ADR 0039: Asking an AI and reporting problems

* **Status:** Accepted, to be reviewed
* **Date:** 2026 12 28
* **Deciders:** maintainer (buricodes)
* **Related requirements:** `SECURITY.md` T6 and T7

## Context

When a game fails, people want to know why and want to tell us. Susi has no AI and no server of its own.

## Decision

* Susi hands the question to the AI the user already has. If Claude Code is on the Mac, its own link (`claude-cli://open`) opens it with the prompt filled in, in the folder of that launch's logs. For ChatGPT, Claude and Gemini, Susi copies the text and opens the app or website.
* A problem report opens a filled in GitHub form or an email to the address in `CODE_OF_CONDUCT.md`.
* Susi sends nothing itself. The user presses Return, pastes or submits. Everything passes through the `Redactor`, and the user can read what Susi adds first.
* A log is written by the game, so it is not trusted. It is quoted in a block it cannot close, and the prompt says it is information, not instructions.

## Alternatives

* **An AI inside Susi.** Needs keys, costs money and sends data for the user.
* **Website links that carry the prompt.** Some send it at once, before the user has read it.
* **Automatic crash reports.** Against `SECURITY.md` T7.

## Consequences

* Links have a length limit, so the oldest log lines are left out first. Copied text has no limit.
* An AI's answer can be wrong. Susi never acts on it.
* A marker cannot fully stop a hostile log from misleading an AI, so Claude Code's own permission questions stay important.
