<p align="center"><img src="docs/images/logo.png" width="160" alt="Susi logo: a simple piece of nigiri sushi, a red slice over white rice, on a black rounded tile"></p>

# Susi (working name)

An open source macOS application that makes it easier to install, configure, launch and troubleshoot selected Windows games on Apple Silicon Macs, by managing existing compatibility technology rather than replacing it.

> Status: early alpha. Susi installs and starts Windows games and Steam on Apple Silicon through its own Wine build, and has run Direct3D 11, Direct3D 12 and Vulkan games. Nothing has passed full verification yet, so every result below is "partially working".

## Install

Paste this into Terminal:

```bash
curl -fsSL https://playsusi.xyz/install | bash
```

It downloads Susi, checks the file's fingerprint and puts Susi in Applications. It never asks for your password. Susi is not signed with an Apple Developer ID yet, and macOS does not check apps installed this way, so [read the script](Scripts/install.sh) first if you want to know what it does. Then continue with step 3.

Or install it by hand:

1. Download `Susi.dmg` from the [latest release](https://github.com/buricodes/susi/releases/latest), open it and drag Susi to Applications.
2. Open Susi. This alpha is not signed with an Apple Developer ID, so macOS blocks it the first time. If you trust it, open System Settings, Privacy & Security, and choose Open Anyway next to Susi. You can also [build it yourself](#building-from-source).
3. In Susi, choose Get Wine, then Download (about 90 MB). Susi checks the file before installing it in its own folder.
4. Set up Steam or Epic, or add a Windows program you already have.

If Susi says Rosetta 2 is missing, run `softwareupdate --install-rosetta` in Terminal, then open Susi again.

### Update

Susi looks for a new version once a day and asks before installing it. On 0.2.1 or older, quit Susi and run the same Terminal command again. Your games and settings stay as they are. What is new is in the [changelog](CHANGELOG.md).

<p align="center"><img src="https://playsusi.xyz/app/library.webp" width="820" alt="The Susi library: Cyberpunk 2077 across the top with a Play button, and Control, God of War, Stardew Valley and Terraria below it"><br><sub>An example library, not a list of tested games. See the results below. Game names and artwork belong to their owners.</sub></p>

## Try your game and tell us

Susi gets better every time someone tries a new game. If yours works, share the setup. If it does not, report it or fix it. [How to help](CONTRIBUTING.md) takes you through it, and you do not need to write code.

## What Susi does

* **Library.** Add a game you already have, run an installer, or set up Steam and let Susi find the games you install there. Steam checks ownership and updates as usual; you sign in only in Steam's own window.
* **Graphics, chosen for you.** Susi reads a game's program (without running it) to see its engine and whether it uses DirectX 9, 11 or 12, Vulkan or OpenGL, and picks a starting setup: DXMT (Direct3D 11 on Metal), Apple's D3DMetal (Direct3D 12) if you have imported it, or Wine's own. You can change it per game and per program.
* **Frozen game rescue.** While a game runs, Susi watches its processor use. If it looks frozen, or a game crashes, Try Another Setup switches to the next sensible graphics setup and starts it again.
* **What worked.** After a good run of 10 minutes or more, Susi remembers the setup, and Share Setup saves a draft profile and test record you can send in for review.
* **Diagnostics in plain English.** Logs are kept per launch with personal details removed, common problems are explained, and Export Diagnostics makes a zip for bug reports.
* **Windows components.** Microsoft Visual C++ and Wine Mono (.NET) are installed when a game needs them, from checked downloads.

## Results so far

Tested on one Mac with an Apple M5 and macOS 26. Details and test records are in [docs/GAME_TESTS.md](docs/GAME_TESTS.md) and [test-records/](test-records/); the list generated from the catalogue is [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md).

| Game | Graphics | Result |
|---|---|---|
| Black Myth: Wukong Benchmark Tool (Steam) | Direct3D 12 on D3DMetal | Full run, 80 FPS average at 900 x 1600, Low, frame generation off |
| Black Myth: Wukong Benchmark Tool (Steam) | Direct3D 11 on DXMT | Full run, 60 FPS average at 900 x 1600, Low, frame generation on; partially working |
| Supermarket Together (Steam) | Direct3D 11 on DXMT | Played: smooth, controls and sound work; partially working |
| Unigine Heaven 4.0 | Direct3D 11 on DXMT | Score 1044, 41 FPS; partially working |
| Unigine Valley 1.0 | Direct3D 11 on DXMT | About 40 FPS, sound must be off; partially working |
| Unigine Superposition | Direct3D 11 on DXMT | Runs; partially working |
| people watching | Direct3D 11 on DXMT | Plays; partially working |
| Red Dead Redemption 2 (Steam) | Direct3D 12 on D3DMetal | Story mode played on earlier Susi runtimes, about 48 to 50 FPS at 2560 x 1080 with DLSS on (2026-12-24); no test record yet |
| Freedoom (GZDoom) | Vulkan through MoltenVK | Plays briefly; no test record yet |

Games with kernel anti cheat (for example GTA Online) cannot run; see [docs/UNSUPPORTED.md](docs/UNSUPPORTED.md).

## What this is not

* Not a Windows reimplementation, CPU emulator or new DirectX translator.
* Not a way around DRM, anti cheat or game ownership.
* Not a promise that every Windows game will run.

## Requirements (provisional)

* Apple Silicon Mac (M1 or later).
* macOS 15 Sequoia or later ([ADR 0006](docs/adr/0006-minimum-macos-version.md)).
* Rosetta 2 installed.
* Legally obtained copies of any games you want to play.
* For Direct3D 12: Apple's Game Porting Toolkit 3.0 ("Evaluation environment for Windows games 3.0"), downloaded by you from Apple with your Apple ID and imported in Susi's Settings. Susi never ships or redistributes it ([ADR 0014](docs/adr/0014-d3dmetal-from-the-users-toolkit.md)).

## Building from source

See [docs/BUILDING.md](docs/BUILDING.md). In short, on an Apple Silicon Mac with macOS 15 or later, Xcode 26 or later and Homebrew:

```bash
make bootstrap && make build && make test && make run
```

Susi can download the Wine runtime for you. To build it yourself, follow the guide.

## Documentation

* Product requirements: [docs/PRD.md](docs/PRD.md)
* Engineering approach: [docs/APPROACH.md](docs/APPROACH.md)
* Architecture: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
* Security policy and threat model: [SECURITY.md](SECURITY.md)
* Roadmap: [docs/ROADMAP.md](docs/ROADMAP.md)
* How Susi was built: [docs/HISTORY.md](docs/HISTORY.md)
* Game test notes: [docs/GAME_TESTS.md](docs/GAME_TESTS.md)
* What cannot run (anti cheat, DRM, launchers): [docs/UNSUPPORTED.md](docs/UNSUPPORTED.md)
* Building from source: [docs/BUILDING.md](docs/BUILDING.md)
* Going public checklist: [docs/GOING_PUBLIC.md](docs/GOING_PUBLIC.md)
* Getting started with Claude Code: [docs/GETTING_STARTED_WITH_CLAUDE_CODE.md](docs/GETTING_STARTED_WITH_CLAUDE_CODE.md)

## Licence

[Apache License 2.0](LICENSE), chosen in [ADR 0007](docs/adr/0007-project-licence.md). Third party components are listed in [THIRD_PARTY.md](THIRD_PARTY.md); some, such as Wine, are under the LGPL, and their source is published beside the runtime in each release.

## Acknowledgements

This project stands on the work of the Wine project and the wider compatibility community. Where we find bugs in upstream components, we aim to report and fix them upstream.
