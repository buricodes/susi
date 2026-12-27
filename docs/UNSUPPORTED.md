# What Susi cannot run, and why

Susi manages Wine on macOS; it does not change how games protect themselves. Some games will not run, and Susi will never work around the protections that stop them (`CLAUDE.md` golden rule 2, `docs/PRD.md` section 7.3). This page says what to expect before anyone spends money on a game (roadmap item P3.6).

A game known not to work gets the profile status `incompatible`, with the reason in `compatibility.knownIssues` (`docs/PROFILE_SCHEMA.md`).

## Anti cheat

Anti cheat software checks the computer for cheating tools, often at a deep level. That is the most common reason a game cannot run.

| Kind | Examples | In Susi |
|---|---|---|
| Kernel level anti cheat | Riot Vanguard, FACEIT, Call of Duty's Ricochet | **Never.** These need a Windows kernel driver, and Wine cannot load Windows drivers |
| Anti cheat with an opt in mode for Wine on Linux (Proton) | Easy Anti-Cheat, BattlEye | **Only if the game's developer has turned on Wine support, and even then expect it to fail.** That support is built and tested for Valve's Proton on Linux, not for Wine on macOS. Many developers leave it off: GTA Online, for example, uses BattlEye without it |
| Steam's own Windows service | The "Steam Service Error" dialog asking for administrator rights | **Not installed.** Susi never asks for administrator rights (golden rule 7). Choose Cancel; games install and run without it. Only some anti cheat systems need it |

Story or single player modes of games whose online modes use anti cheat sometimes still run. It depends on the game, so check each one.

## DRM and ownership checks

| Kind | In Susi |
|---|---|
| Steam's own checks (Steamworks) | **Work as normal.** Steam starts every Steam game itself (ADR 0012), so Steam checks ownership, updates the game and syncs cloud saves |
| Other DRM inside games, such as Denuvo | **Per game.** Some games protected this way run under Wine, others refuse or use up activations. Susi does nothing to help or hinder it |
| Licence or ownership checks of any kind | **Never bypassed.** Susi only runs games the user is entitled to, through the official client |

## Launchers and stores

| Launcher | In Susi today |
|---|---|
| Steam | **Supported** (Phase 3): set up, sign in yourself in Steam's window, install and play from Susi's Library |
| Rockstar Games Launcher (needed for GTA V and Red Dead Redemption 2, also when bought on Steam) | **Not tested yet.** It is built on a web browser engine like Steam, so it may need the same kind of fix as Steam's sign in window |
| Epic Games Launcher | **Being tested** (ADR 0024): Susi sets it up from Epic's official installer and you sign in yourself in its window. Games with anti cheat, such as Fortnite, do not work |
| EA app, Ubisoft Connect, Battle.net | **Not supported yet.** Later phases may try them |
| Game specific launchers (a small window before the game) | **Often work**, sometimes with Wine's own graphics for the launcher (for example Unigine Superposition, `docs/GAME_TESTS.md`) |

## Graphics and other limits of the current build

| Limit | Effect |
|---|---|
| Direct3D 12 | **Not supported yet.** Needs vkd3d with Vulkan, or Apple's D3DMetal, which Susi cannot ship (ADR 0003) |
| Vulkan | **Supported since 2026-10-15** through MoltenVK in Susi's Wine build (ADR 0013); Freedoom on GZDoom played with it. Red Dead Redemption 2 can use Vulkan or Direct3D 12 (D3DMetal), neither tried with it yet |
| 32 bit games | **Often slow or crash** under Rosetta on Apple Silicon (`docs/GAME_TESTS.md`). Prefer 64 bit games |
| Controllers | Untested so far |

## Before buying a game

1. Look at its Steam page: **System Requirements** should list Windows. Steam asks developers to say on the store page when a game uses anti cheat, so look for that section.
2. Avoid anything with kernel level anti cheat, and anything that only offers Direct3D 12 or Vulkan until Susi supports them.
3. Steam refunds a game asked for within 14 days of buying and played for less than 2 hours.
