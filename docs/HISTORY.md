# How Susi was built

Susi started on 12 October 2026. The first public version came out on 28 December 2026.

Until 28 December it was built in a private repository. Those commits are part of this repository too: 137 in October, 21 in November and the rest in December, over 19 days of work. When they were joined to this one, a personal email address, two private note paths and tool credit lines were removed, and other products' names were taken out of the commit messages.

## October: does it work at all?

| Date | What happened |
|---|---|
| 12 October | The project starts with its requirements, security rules and small Windows test programs. Our own Wine build draws its first Direct3D 11 picture on an M5 Mac. By the end of the day the app can install a Windows program, start it and stop it. |
| 13 October | The first real programs. Unigine Superposition runs from start to finish, with different graphics for its launcher and its benchmark. Recent Unity games get working mouse input. |
| 14 October | Unigine Heaven and Valley get the first test records. Steam's sign in window appears after its web pages are made to draw in one process. |
| 15 October | The first Steam game, Supermarket Together, is played through Susi. Vulkan works, and Freedoom runs on it. |
| 16 October | The Black Myth: Wukong benchmark runs in full: 60 FPS on Direct3D 11 with frame generation on, then 80 FPS on Direct3D 12 with it off, both at low settings and 900 x 1600. Susi learns to spot frozen games and offer another setup. |
| 17 and 18 October | The Rockstar Games Launcher can be set up. Each Windows environment gets its own private user folders. |
| 25 October | Red Dead Redemption 2 starts and plays in Susi, after a week spent on a sign in window nobody could see. |
| 26 October | The first full redesign, with a retro look. |
| 31 October | The Epic Games Launcher can be set up. |

## November: more games, a new look

| Date | What happened |
|---|---|
| 1 November | Epic installs stop failing, because Windows programs can now notice changes in a folder. |
| 22 November | Games can play their videos. |
| 29 and 30 November | The dark glass design replaces the retro one. Steam and Epic libraries, achievements and popular games appear inside Susi. |

## December: ready for other people

| Date | What happened |
|---|---|
| 24 December | The interface loses its boxes. Ordinary Windows apps are welcome too, and DLSS can be switched on for one game at a time. |
| 28 December | Susi 0.2.0 is the first public version, with a Wine it can download by itself. Versions 0.2.1 and 0.3.3 follow the same day. Susi can now update itself. |

## What did not work

* Some 32 bit Windows programs still crash or hang, because of a limit in Wine on macOS.
* Direct3D 12 with frame generation switched on freezes the Wukong benchmark.
* Games with kernel anti cheat cannot run, and Susi will not try to get around that ([UNSUPPORTED.md](UNSUPPORTED.md)).
* No game has passed our full checks yet ([COMPATIBILITY.md](COMPATIBILITY.md)).

## Read more

* What changed in each version: [CHANGELOG.md](../CHANGELOG.md)
* Every game test, including the failed ones: [GAME_TESTS.md](GAME_TESTS.md)
* Why things were built the way they are: [decision records](adr/README.md)
* The projects Susi is built on: [THIRD_PARTY.md](../THIRD_PARTY.md)
* What comes next: [ROADMAP.md](ROADMAP.md)
