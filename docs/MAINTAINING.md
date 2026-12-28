# Maintaining Susi

What the maintainer does to keep the project healthy. How to contribute is in `CONTRIBUTING.md`; how to report a security problem is in `SECURITY.md`.

## Releasing a version

Pick the number: fixes only, raise the last one (0.2.1 to 0.2.2). New features, raise the middle one (0.2.2 to 0.3.0).

1. Move the notes under "Unreleased" in `CHANGELOG.md` to a new heading, such as `## 0.2.2 (2027-01-10)`, and commit.
2. On an up to date `main`, without pushing, run `make release VERSION=0.2.2`. It checks everything, sets the version, builds `build/Susi.dmg`, points `Scripts/install.sh` at it, commits, and saves a **draft** release on GitHub. Nothing is public yet.
3. Download `Susi.dmg` from the draft, open it, and start Steam and one game.
4. Run `make publish VERSION=0.2.2`. It publishes the draft as the latest release and pushes `main`. The website's download button and the Terminal command follow by themselves.

Run `make real-tests` before a release that touches launching, stores or Wine (`docs/TESTING.md` section 2.5).

### The signing key

Susi only installs updates signed with the key in the maintainer's Keychain (ADR 0038). `make release` stops if this Mac does not have it. How to make it and print its public half is in `Packages/UpdateKit/README.md`. Keep a copy outside the repository.

### If a release is broken

Do not delete it: people may be downloading it. Mark the previous release as latest on GitHub, revert the version commit in `Scripts/install.sh`, then fix the problem and release the next number. Never replace the file of a published release, because its fingerprint is already in use.

### The Wine runtime

Every version of Susi downloads its runtime from the release named in `Runtimes/runtimes.json`, so that release must stay published. A new runtime is packed with `Scripts/package-runtime.sh`, needs its source beside it (`Scripts/package-sources.sh`) and gets a new entry (ADR 0018).

## Every week

| Look at | Do |
|---|---|
| New issues | Answer within a week, even if only to say thank you. Add a label from the table below. Ask for the zip from Export Diagnostics if it is missing. |
| Compatibility reports | Thank the reporter. If you can reproduce the result, update the profile and test record, then run `make compatibility`. |
| Pull requests | Check that CI is green and that the author says how they tested it. For a game fix, play it before merging. Use Squash and merge. |
| Dependabot | Read what changed, then merge if CI is green. |
| Security reports | Answer within 5 working days, in private. |

| Label | Meaning |
|---|---|
| `bug` | Something in Susi is broken |
| `compatibility` | How a game runs |
| `enhancement` | An idea |
| `needs info` | Waiting for the reporter. Close after 30 days without an answer, kindly |
| `good first issue` | Small, explained, and safe for a newcomer |
| `help wanted` | Useful, and nobody is working on it |

## Pull requests from outside

CI runs on every pull request with read only access and no secrets. Look at changes to `.github/`, `Scripts/`, `Runtimes/runtimes.json` and `Package.swift` files with extra care, because those can change what other people download or run.
