# Scripts

Build, lint, packaging and environment scripts.

Rules (from `SECURITY.md` and `CLAUDE.md`):

* Never require `sudo` or change macOS security settings.
* Never use `eval` or `sh -c`. Quote every variable.
* Read only unless the script's name and README say otherwise.

| Script | Purpose |
|---|---|
| `check-environment.sh` | Prints Mac, macOS, Xcode, Rosetta and disk details for `docs/FEASIBILITY.md` (roadmap item P0.1) |
