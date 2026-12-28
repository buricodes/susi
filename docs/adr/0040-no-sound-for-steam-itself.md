# ADR 0040: No sound for Steam itself

* **Status:** Accepted, to be reviewed
* **Date:** 2026 12 28
* **Deciders:** maintainer (buricodes)
* **Related requirements:** FR-STM-01, ADR 0011

## Context

On a new install, Steam sometimes stayed on its logo and closed instead of showing its sign in page. In repeated first starts from the same copy, 4 of 9 failed, each with `Assertion failed: !status` from Wine's `mmdevapi`.

When it starts, `steam.exe` asks every speaker and microphone about many sound formats, about 200 questions on a Mac with ten sound devices. Sometimes macOS's own sound library stops with an illegal instruction during this (`caulk`, used by CoreAudio), Wine ends the thread's program, and Steam's web pages close with it.

The fault is not in Wine. A small Mac program that makes the same CoreAudio calls crashes when built for Intel and run by Rosetta, and did not when built for Apple Silicon. Checking only speakers or only microphones did not crash. It happens with and without `ROSETTA_ADVERTISE_AVX`. Seen on macOS 26 with an M5.

## Options considered

1. **Leave it and tell people to try again.** The first thing a new user does would fail some of the time.
2. **Switch sound off for `steam.exe`.** Works with the published runtime.
3. **Switch sound off for `steamwebhelper.exe`.** Tried first; 2 of 6 starts still failed, because the web pages do not ask these questions.
4. **Change Wine to answer format questions without opening the device.** Would help every program, but needs a new runtime and testing with games.

## Decision

Option 2. In 12 fresh starts from the same copy, the sign in page appeared every time. Every launch writes an empty `winecoreaudio.drv` override for `steam.exe`. Games and `steamwebhelper.exe`, which shows the store, are separate programs and keep their sound.

## Consequences

* Anything `steam.exe` plays or records itself is silent, such as voice chat it handles.
* Other programs that check speakers and microphones together can still crash this way. Option 4 is the lasting fix, after which this override can go.
