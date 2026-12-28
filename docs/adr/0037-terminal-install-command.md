# ADR 0037: A Terminal command that installs Susi

* **Status:** Accepted, to be reviewed
* **Date:** 2026 12 28
* **Deciders:** maintainer (buricodes), who asked for a curl command
* **Related requirements:** `SECURITY.md` T4, T8 and T9, ADR 0018

## Context

Releases are signed ad hoc, so people who download `Susi.dmg` in a browser must approve Susi in System Settings. Many Mac tools also offer a one line Terminal command, and the maintainer wants one for Susi.

## Decision

`curl -fsSL https://playsusi.xyz/install | bash` runs `Scripts/install.sh`. The website only forwards to the file on `main` in this repository, so there is one copy and its history is public.

* The script holds the version and SHA 256 of one release. It downloads that `Susi.dmg` over HTTPS and stops if the fingerprint differs.
* It installs to `/Applications`, or to `~/Applications` when the user cannot write there. It never uses `sudo`.
* It replaces an older Susi only when the new one is ready, and puts the old one back if the last step fails. It refuses to touch another app called Susi or to run while Susi is open.
* It does not install Rosetta 2; it prints Apple's command.

## Consequences

* macOS marks files from browsers as quarantined, and Gatekeeper checks those. `curl` does not add the mark, so Susi opens without Open Anyway. The script removes no mark and changes no setting, but the reader should know that macOS does not check the app this way. `README.md` says so and links to the script.
* Whoever controls the website or `main` controls what the command runs. A Developer ID signature would let the script check who made the app; until then the fingerprint protects only against a changed release file.
* Every release must update the version and fingerprint in the script after the release is published (`Scripts/README.md`).
