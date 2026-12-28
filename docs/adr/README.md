# Architecture Decision Records

| ADR | Title | Status |
|---|---|---|
| 0001 | Native Swift and SwiftUI application | Accepted |
| 0002 | Manage existing runtimes rather than build our own | Accepted |
| 0003 | No bundled proprietary components without confirmed rights | Accepted |
| 0004 | Game profiles are declarative data | Accepted |
| 0005 | First runtime route: our own Wine build with a small patch set | Accepted |
| 0006 | Minimum macOS version: macOS 15 Sequoia on Apple Silicon | Accepted |
| 0007 | Project licence: Apache 2.0 | Accepted |
| 0008 | First graphics path: DXMT for Direct3D 10 and 11 | Accepted |
| 0009 | The app is a Swift package, packaged by a script | Accepted |
| 0010 | No App Sandbox | Accepted |
| 0011 | The Steam client is a library entry with its own prefix | Accepted |
| 0012 | Steam games are found in Steam's manifests and started by Steam | Accepted, to be reviewed |
| 0013 | Vulkan through MoltenVK in our Wine build | Accepted |
| 0014 | Direct3D 12 through the user's own D3DMetal on a CrossOver source runtime | Accepted, to be reviewed |
| 0015 | Starting settings from the game's own files | Accepted, to be reviewed |
| 0016 | Spotting frozen games and trying another setup | Accepted, to be reviewed |
| 0017 | Remembering good runs and sharing setups as drafts | Accepted, to be reviewed |
| 0018 | Susi installs its Wine runtime from a pinned archive | Accepted |
| 0019 | Each Windows environment has its own private user folders | Accepted |
| 0020 | D3DMetal for individual programs | Accepted, to be reviewed |
| 0021 | CodeWeavers' MoltenVK and Wine's Vulkan renderer on CrossOver based runtimes | Accepted, to be reviewed |
| 0022 | Allowlisted game settings workarounds | Accepted, to be reviewed |
| 0023 | A retro interface with Steam's cached cover art | Superseded in part by 0027 (cover art still holds) |
| 0024 | The Epic Games Launcher as a store client | Accepted, to be reviewed |
| 0025 | AVX and .NET launch settings for Rosetta | Accepted, to be reviewed |
| 0026 | Video playback in the Wine runtime with GStreamer | Accepted, to be reviewed |
| 0027 | A dark glass interface | Superseded in part by 0033 |
| 0028 | Store libraries, a Developer shelf and popular games to get | Accepted, to be reviewed (Library layout superseded by 0033) |
| 0029 | Launch options for named programs | Accepted, to be reviewed |
| 0030 | DLSS for one game at a time | Accepted, to be reviewed |
| 0031 | Ordinary Windows apps beside games | Accepted, to be reviewed |
| 0032 | Wine without Rosetta before macOS 28 | Proposed |
| 0033 | An interface without boxes, with characters that step out | Accepted, to be reviewed |
| 0034 | Windows tools for each environment | Accepted, to be reviewed |
| 0035 | Adding a program inside the window | Accepted, to be reviewed |
| 0036 | Showing Steam downloads | Accepted, to be reviewed |
| 0037 | A Terminal command that installs Susi | Accepted, to be reviewed |
| 0038 | Susi updates itself | Accepted, to be reviewed |
| 0039 | Asking an AI and reporting problems | Accepted, to be reviewed |
| 0040 | No sound for Steam itself | Accepted, to be reviewed |

## Backlog (to be decided in Phase 0)

* Storage: JSON only or JSON plus SQLite

Copy `0000-template.md` to create a new ADR with the next number.
