# ADR 0025: AVX and .NET launch settings for Rosetta

* **Status:** Accepted, to be reviewed
* **Date:** 2026 11 22
* **Deciders:** maintainer (buricodes), who asked for whatever makes games run ("as long as it works i'm fine with that")
* **Related requirements:** FR-RT-01, ADR 0014, ADR 0021

## Context

Susi's Wine runtimes are x86 programs running under Rosetta. Two settings change how Rosetta and .NET behave there:

* `ROSETTA_ADVERTISE_AVX=1` makes Rosetta tell x86 programs that the processor supports AVX and AVX2 (macOS 15 and later). Many recent games refuse to start, or pick slower code, without AVX.
* `DOTNET_EnableWriteXorExecute=0` turns off a .NET 7 and 8 memory protection that fails under Rosetta. Some launchers and tools are .NET programs.

## Options considered

1. **Leave both unset.** Games that need AVX keep failing.
2. **Let profiles opt in.** Needs both names in the profile environment allowlist and a profile for every game that needs them, which users cannot know in advance.
3. **Pass both on every launch of the runtimes that already get `WINEMSYNC`.**

## Decision

Option 3. Both settings join `WINEMSYNC` in `WineRuntime`'s runtime settings, so every command on those runtimes gets them. Runtimes built from WineHQ's source are unchanged.

## Consequences

* Programs see AVX and AVX2. Games that already work (Red Dead Redemption 2, Grand Theft Auto V, Steam, the Epic Games Launcher) need a quick check through Susi, because some games choose different code when AVX is present.
* There is no way to turn either setting off per game. Revisit with a profile option only if a game is found that breaks with them.
