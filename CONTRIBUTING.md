# Contributing

Thank you for helping. This project succeeds through careful, reproducible work, and every kind of contribution counts.

## Ways to contribute

* **Compatibility reports:** use the compatibility report issue template and follow `docs/TESTING.md`.
* **Working setups:** when a game runs well, Susi remembers the setup after 10 minutes without freezing. **Game Details, Share Setup…** saves a zip with a draft profile (`Profiles/<id>.json`, always `untested`) and a draft test record (`test-records/<id>/<date>.json`). Fill in every "Fill in" note, set each step to pass or fail for what you saw, then attach the zip to a compatibility report or open a pull request with the two files. A maintainer reproduces it before any status changes; `make compatibility` then updates `docs/COMPATIBILITY.md`.
* **Bug reports:** use the bug report template with exact versions and redacted diagnostics.
* **Documentation:** fixes and clarifications are always welcome.
* **Code:** pick an issue labelled `good first issue` or `help wanted`, or discuss a proposal in an issue first.

## Before you write code

1. Read `CLAUDE.md` (it applies to humans too), `docs/CODING_STANDARDS.md`, `docs/APPROACH.md` and `SECURITY.md`.
2. Check `docs/ROADMAP.md`; we do not accept work from future phases yet.
3. For anything large, open an issue to agree the approach first.

## Development setup

See `docs/BUILDING.md`. Run `make build`, `make test` and `make lint` before opening a pull request; CI runs the same commands.

## Pull requests

* One concern per pull request.
* Reference requirement IDs and issues (for example `[FR-LCH-03]`, `Fixes #12`).
* Include tests. Explain anything you could not test.
* Complete the security checklist in the pull request template.
* New dependencies need discussion and a `THIRD_PARTY.md` entry.

## AI assisted contributions

You may use AI tools. You are responsible for every line you submit: you must understand it, have built and tested it, and be able to explain it in review. State in the pull request description if a substantial part was AI generated.

## What we will not accept

* Anything that bypasses DRM, anti cheat or ownership checks.
* Anything that collects or automates store credentials.
* Proprietary binaries or copyrighted game assets.
* Profiles containing commands or scripts.

## Code of conduct

We follow the Contributor Covenant (version 2.1). Be kind, be patient, and assume good faith.

## Language

Use UK English in documentation and UI strings.
