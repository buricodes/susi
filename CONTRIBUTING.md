<p align="center"><img src="https://playsusi.xyz/app/game-page-games.webp" width="820" alt="The page of Red Dead Redemption 2 in Susi, with a Play button, and more games below it"><br><sub>An example library, not a list of tested games. Game names and artwork belong to their owners.</sub></p>

# Help Susi run more games

**The most useful thing you can do is try a game you own.** So far Susi has been tested on one Mac with a handful of games, so whatever you play is probably news to us.

You do not need to write code. If your game works, tell us. If it does not, report it, or fix it and open a pull request.

```mermaid
flowchart TD
    A[Play your game in Susi] --> B{Does it run well?}
    B -- Yes --> C[Share Setup]
    B -- No --> D[Try Another Setup]
    D -- Works now --> C
    D -- Still broken --> E[Export Diagnostics]
    C --> F[Report it, or open a pull request]
    E --> F
```

## 1. Try your game

1. [Install Susi](README.md#install).
2. Set up Steam or Epic and install a game you own, or add a Windows program you already have.
3. Look it up in the [compatibility list](docs/COMPATIBILITY.md) and in [what cannot run](docs/UNSUPPORTED.md). Games with kernel anti cheat will not start, and we do not work around that.
4. Play for at least 15 minutes. Save, quit, and load your save again.

<p align="center"><img src="docs/images/add-a-game.jpg" width="720" alt="The Add a Windows game page, with a Choose File button and room to drop a file"></p>

## 2. Tell us what happened

Open the game's page and scroll down to find these buttons. They save a zip on your Mac and upload nothing. For an Epic game, use **Export Diagnostics…** on the Epic Games Launcher's page instead, and describe the setup in your report. Susi removes your user name and home folder from the files, but look through them before you share them.

<p align="center"><img src="docs/images/share-and-export.png" width="820" alt="Two parts of a game's page: Last good run with a Share Setup button, and Files with an Export Diagnostics button"></p>

| Your game | Do this |
|---|---|
| **Works** | Play for 10 minutes or more and close it normally, so that Susi remembers the setup. Press **Share Setup…**, fill in the notes marked "Fill in", and attach the zip to a [compatibility report](https://github.com/buricodes/susi/issues/new?template=compatibility_report.md) |
| **Does not work** | Press **Try Another Setup** if Susi offers it. If the game still fails, press **Export Diagnostics…** and attach the zip to a [compatibility report](https://github.com/buricodes/susi/issues/new?template=compatibility_report.md) |
| **Works, but Susi itself has a bug** | Send a [bug report](https://github.com/buricodes/susi/issues/new?template=bug_report.md) |

A good report says what you saw, where it stopped, and which Mac, macOS and Susi versions you have. "Black screen after the logo, sound still plays" helps far more than "does not work". Reports about games that fail are as welcome as the ones that work.

## 3. Fix it yourself

Many games need only the right settings, and those live in a small text file called a profile. No Swift needed.

| The fix is | Where it goes |
|---|---|
| Settings for one game: graphics choice, launch options, a Windows component | A profile in [`Profiles/`](Profiles/), in the [profile format](docs/PROFILE_SCHEMA.md), with a test record in [`test-records/`](test-records/). **Share Setup…** writes a draft of both |
| Something in Susi | The Swift packages in [`Packages/`](Packages/). See the [architecture](docs/ARCHITECTURE.md) |
| Something in Wine or a graphics layer | Usually best fixed in that project. Tell us, so that Susi can pick it up |

To build Susi, follow [Building from source](docs/BUILDING.md). In short:

```bash
git clone https://github.com/buricodes/susi.git
cd susi
make bootstrap && make build && make test && make run
```

Looking for something to start with? A game that is not in the compatibility list yet is the best first contribution. For anything large, open an issue first so that we agree on the approach before you spend your time.

## 4. Use AI if you like, but make it work

You are welcome to use Claude Code, Codex, Cursor or any other AI tool. Point it at [`CLAUDE.md`](CLAUDE.md) and the [coding standards](docs/CODING_STANDARDS.md), which hold the rules for people and AI alike.

The pull request still has to be good, and it is yours:

* **You ran it.** For a game fix, you played the game with your change on a real Mac. An AI saying that it should work is not a test.
* **You understand it** and can explain every line in review.
* **You say so.** Tick the AI box in the pull request if AI wrote a substantial part.

We close pull requests that nobody has run.

## 5. Open the pull request

- [ ] It does one thing.
- [ ] `make build`, `make test` and `make lint` pass. GitHub runs them too.
- [ ] For a game: what happened before, what happens now, your Mac, macOS and game version, and how long you played. A screenshot or short clip helps.
- [ ] If people will notice the change: a line under "Unreleased" in [`CHANGELOG.md`](CHANGELOG.md).
- [ ] For code: tests, and a plain note of anything you could not test.
- [ ] The checklist in the pull request template is filled in.

New games start as `untested`. A maintainer reproduces your result before the status changes, following the [testing guide](docs/TESTING.md).

## What we cannot accept

* Anything that gets around DRM, anti cheat or proof that you own a game.
* Anything that collects or fills in store passwords.
* Games, Microsoft files, Apple's D3DMetal, or artwork that is not yours to share.
* Profiles that contain commands or scripts.
* New dependencies that were not agreed in an issue first.

Found a security problem? Follow [SECURITY.md](SECURITY.md) instead of opening a public issue.

## Be kind

We follow the [Contributor Covenant](CODE_OF_CONDUCT.md). Be patient and assume good faith. Please write documentation and app text in UK English.
