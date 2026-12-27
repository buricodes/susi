# ADR 0029: Launch options for named programs

* **Status:** Accepted, to be reviewed
* **Date:** 2026 12 24
* **Deciders:** maintainer (buricodes), who approved per game fixes in our Wine build, the profile field and `-nobattleye` for Grand Theft Auto V's story mode on 2026-12-24
* **Related requirements:** FR-PRF-01, ADR 0005, ADR 0012, ADR 0020, ADR 0024, `docs/PROFILE_SCHEMA.md`

## Context

Some games need a launch option before they work. When a store starts the game, Susi only starts the store, so the options in a profile never reach the game. For Grand Theft Auto V the player had to type `-nobattleye` into the Epic Games Launcher by hand (2026-11-02). The aim is that pressing Play is enough.

## Options considered

1. **Write the option into the store's own settings file.** Different for every store, tied to the account's identifiers, and it changes files the store owns.
2. **Start the game's program directly.** Skips the store's ownership check, which Susi never does.
3. **Let our Wine add options to programs named in a list** when any program starts them, as patch 0004 already does for graphics (ADR 0020).

## Decision

Option 3.

* Profiles get `launch.programArguments`: a program file name and the options it needs. An option must start with `-` and hold no spaces, quotes, slashes or line breaks, so it can never become a path, a second option or another rule.
* Patch 0005 reads `WINE_PROGRAM_ARGUMENTS`, one `<program>=<option>` per line, when a Windows program starts another. It adds an option only if the command line does not have it yet, and logs each one.
* A store client gets the rules of every profile in the reviewed catalogue, because Susi cannot know which game the player will start from it. Any other game gets only its own profile's rules. Profiles the user makes cannot add rules.
* First rule: `-nobattleye` for `PlayGTAV.exe`. It is Rockstar's own option for playing the story without BattlEye. It does not get around anti cheat: without BattlEye, GTA Online refuses the player. BattlEye does not run in Wine at all, so nothing that worked is lost. Rules that would let a game pass an anti cheat check it should fail are not acceptable (`CLAUDE.md` golden rule 2).

## Consequences

* `RealProgramArgumentsTests` passed on 2026-12-24 with `wine-cx26.3-r5`, a clone of `wine-cx26.3-r4` with only `ntdll.so` rebuilt.
* Runtimes without patch 0005 ignore the setting, so games start there as before, without the option.
* A store that is already running keeps the rules it was started with.
* The runtime archive must be rebuilt for other users to get this.
