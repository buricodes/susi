<p align="center"><img src="docs/images/logo.png" width="160" alt="Susi logo: a piece of nigiri sushi orbited by a ring, like a planet"></p>

# Susi (working name)

An open source macOS application that makes it easier to install, configure, launch and troubleshoot selected Windows games on Apple Silicon Macs, by managing existing compatibility technology rather than replacing it.

> Status: Phase 2 (first gaming MVP). The core prototype is complete: the app installs and launches Windows programs, including Direct3D 11, on Apple Silicon through our own Wine build with DXMT. Nothing here is ready for players yet.

## What this is

* A native SwiftUI game library for Windows games on your Mac.
* A manager for compatibility runtimes, Windows prefixes and per game profiles.
* A diagnostics tool that tells you why a game failed, in plain English.
* A community maintained, evidence based compatibility database.

## What this is not

* Not a Windows reimplementation, CPU emulator or new DirectX translator.
* Not a way around DRM, anti cheat or game ownership.
* Not a promise that every Windows game will run.

## Requirements (provisional)

* Apple Silicon Mac (M1 or later).
* macOS 14 Sonoma or later (to be confirmed).
* Rosetta 2 installed.
* Legally obtained copies of any games you want to play.

## Building from source

See [docs/BUILDING.md](docs/BUILDING.md). In short, on an Apple Silicon Mac with macOS 15, Xcode 16 and Homebrew:

```bash
make bootstrap && make build && make test && make run
```

The Wine runtime the app uses is built separately; the guide covers it.

## Documentation

* Product requirements: [docs/PRD.md](docs/PRD.md)
* Engineering approach: [docs/APPROACH.md](docs/APPROACH.md)
* Architecture: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
* Security policy and threat model: [SECURITY.md](SECURITY.md)
* Roadmap: [docs/ROADMAP.md](docs/ROADMAP.md)
* What cannot run (anti cheat, DRM, launchers): [docs/UNSUPPORTED.md](docs/UNSUPPORTED.md)
* Building from source: [docs/BUILDING.md](docs/BUILDING.md)
* Contributing: [CONTRIBUTING.md](CONTRIBUTING.md)
* Getting started with Claude Code: [docs/GETTING_STARTED_WITH_CLAUDE_CODE.md](docs/GETTING_STARTED_WITH_CLAUDE_CODE.md)

## Licence

[Apache License 2.0](LICENSE), chosen in [ADR 0007](docs/adr/0007-project-licence.md). Third party components are listed in [THIRD_PARTY.md](THIRD_PARTY.md); some, such as Wine, are under the LGPL, and their source is published as `docs/LICENSING.md` requires.

## Acknowledgements

This project stands on the work of the Wine project and the wider compatibility community. Where we find bugs in upstream components, we aim to report and fix them upstream.
