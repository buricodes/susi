# Spikes

Throwaway feasibility experiments for Phase 0. See `docs/APPROACH.md` section 3.4.

Rules:

* Each spike lives in its own folder with a README describing what was tried and what happened.
* Record exact versions: macOS build, Mac model, runtime version and commit, Rosetta status, test binary hash.
* A reproducible failure is a valid and valuable result.
* Spikes need no tests and are never imported by product code.
* Output folders (`Spikes/**/output/`) are ignored by Git.

## Shared helpers

`lib/common.sh` holds the helpers every spike script uses, so none of them is copied:

| Helper | Purpose |
|---|---|
| `fail` | Print a message and stop with exit code 64 |
| `require_label` | Check a run label is safe to use in a folder name |
| `download_verified` | Download a file once and stop if its checksum does not match |
| `use_wine` | Check a Wine binary and its `wineserver`, and that macOS lets it run; sets `wine`, `wineserver` and `wine_version` |
| `stop_wine` | Stop every Wine process for the current prefix |
| `run_with_timeout` | Run a command with a time limit, saving its output; returns 124 on timeout |

