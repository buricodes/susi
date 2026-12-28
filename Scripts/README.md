# Scripts

Build, lint, packaging and environment scripts. Scripts contain no comments (`docs/CODING_STANDARDS.md` section 5.4), so each one is documented here instead.

Rules (from `SECURITY.md` and `docs/CODING_STANDARDS.md` section 7):

* Never require `sudo` or change macOS security settings.
* Never use `eval` or `sh -c`. Quote every variable.
* Read only unless documented below.

## `check-environment.sh` (roadmap item P0.1)

Prints a Markdown table of this Mac's details for `docs/FEASIBILITY.md` section 1: Mac model, chip, memory, macOS version and build, Xcode, Swift, Rosetta 2, Homebrew and free disk space.

```bash
Scripts/check-environment.sh
```

* **Changes nothing.** Uses only tools that ship with macOS.
* Does not stop on the first failure (no `set -e`): if one check fails it prints `unknown` and carries on, because a partial report is still useful.
* Checks `xcode-select` before calling `xcodebuild` or `swift`, because calling those without developer tools installed makes macOS pop up an installer.
* Detects Rosetta 2 by actually running an Intel program (`arch -x86_64 /usr/bin/true`), which is more reliable than looking for files.
* If Rosetta 2 is missing it prints the install command for you to run yourself.

## `build-fixtures.sh` (roadmap item P0.3)

Cross compiles the Windows test programs in `TestFixtures/WindowsPrograms/` into 64 bit Windows executables with MinGW w64, then prints the toolchain version and a SHA 256 hash table for `docs/FEASIBILITY.md` section 2.

```bash
brew install mingw-w64
Scripts/build-fixtures.sh
```

* **Writes only** to `TestFixtures/WindowsPrograms/build/`, which Git ignores.
* Compiler flags:
  * `-Wall -Wextra -Werror`: every warning is an error.
  * `-static-libgcc`: the programs need no MinGW DLLs at run time.
  * `-Wl,--no-insert-timestamp`: leaves the build time out of the executable, so the same source and toolchain always give the same hash.
* `console-hello` is built without the shared window code, so it depends on as little as possible.

## `build-app.sh` (roadmap item P1.9)

Builds the app in release mode and assembles `build/Susi.app` from the `App` package (ADR 0009): the binary goes in `Contents/MacOS`, `App/Info.plist` in `Contents`, and the bundle is signed ad hoc (`codesign --sign -`) so macOS will run it locally. Developer ID signing and notarisation come later (Phase 4).

```bash
make app   # build build/Susi.app
make run   # build it and open it
```

## `make-app-icon.swift` (used by `build-app.sh`)

Turns the square logo `App/Resources/logo.png` into `AppIcon.icns` with every size macOS needs (16 to 1024 pixels). Each size uses Apple's icon grid: the artwork sits in a rounded square inset by 100/1024 of the canvas with a corner radius of 185/824 of the square. The logo fills its whole square, so nothing is cropped: a replacement logo must also be square and reach every edge. Uses only AppKit, Core Graphics and `iconutil`.

```bash
swift Scripts/make-app-icon.swift App/Resources/logo.png AppIcon.icns
```

## `make-test-video.swift` (used by `build-fixtures.sh`)

Writes a two second, 320 by 240, 30 frames per second H.264 MP4 of generated colour gradients for the `video-decode` fixture (`TestFixtures/README.md`). Uses only AVFoundation and Core Video, so the file holds no third party content and needs nothing beyond macOS.

```bash
swift Scripts/make-test-video.swift TestFixtures/WindowsPrograms/build/test-video.mp4
```

* **Writes only the file it is given**, replacing it if it exists.

## `package-runtime.sh` (ADR 0018)

Packs a built Wine runtime folder into `<name>.tar.xz` for Susi's Get Wine section and prints the `runtimes.json` entry for it (name, Wine version, SHA 256, size). The address is added by hand once the file is hosted.

```bash
Scripts/package-runtime.sh ~/Wine/wine-cx26.3-r6 /path/to/output
```

* **Writes only the archive** in the output folder (created if missing). Runs the runtime's own `wine --version` to read its version.
* Leaves out `.DS_Store` files and macOS extended attribute files (`COPYFILE_DISABLE=1`).
* The Wine runtime must already hold its notices in `share/susi/licenses` (written by `Spikes/wine-build/`).
* Compression uses one core and takes a few minutes for a 561 MB runtime (85 MB packed).

## `package-sources.sh` (ADR 0018, `docs/LICENSING.md` rule 4)

Packs the corresponding source of a Wine runtime: the source archives it was built from, with their SHA 256 list, and the patches and build scripts in `Spikes/wine-build/`. Publish the result beside the runtime in the same release.

```bash
Scripts/package-sources.sh wine-cx26.3-r6 /path/to/source-archives /path/to/output
```

* **Writes only** `<name>-sources.tar` in the output folder.

## `package-app.sh` (`make dmg`)

Builds the app and packs it with a link to Applications as `build/Susi.dmg`. The app is signed ad hoc, not with a Developer ID, so macOS asks the user to approve it once (`README.md`, Install).

## `install.sh` (ADR 0037)

What `curl -fsSL https://playsusi.xyz/install | bash` runs. Downloads the release named at its top, checks its SHA 256, and puts `Susi.app` in `/Applications`, or in `~/Applications` if the user cannot write there.

* **Changes** only `Susi.app` in that folder. It works in a temporary folder beside it, which it removes at the end.
* Stops without changing anything on an unsupported Mac, while Susi is open, when the fingerprint is wrong, or when another app has the same name.
* The last line calls `main`, so a download that is cut off runs nothing.
* `release.sh` sets its version and fingerprint at every release.

## `release.sh` (`make release`, `make publish`)

Makes a release in two steps, so that the maintainer can try the draft in between (`docs/MAINTAINING.md`). Needs `gh`, signed in.

* **`prepare <version>`** stops unless `main` is clean, holds everything on GitHub's `main` and has notes for the version in `CHANGELOG.md`. It runs the build, tests and lint, raises the version and build number in `App/Info.plist`, builds `build/Susi.dmg`, updates `install.sh`, signs `build/update.json` with the key in the maintainer's Keychain (`Packages/UpdateKit/README.md`), commits those two files and creates a draft release with the notes and `docs/release-install-notes.md`.
* **`publish <version>`** downloads the draft's file, compares it with the fingerprint in `install.sh`, pushes `main` and makes the release public and latest.

## `real-tests.sh` (regression routine, `docs/TESTING.md` section 2.5)

Runs every test that uses real Wine: prefixes, launches, installs, freeze detection, hand overs, backups, runtime choice, D3DMetal and runtime installs, plus Steam when `LAUNCHKIT_STEAM_PREFIX` is set.

```bash
make real-tests
```

* Uses `RUNTIMEKIT_WINE`, `LIBRARYFEATURE_CROSSOVER_WINE` and `RUNTIMEKIT_GPTK_DMG` when set, otherwise the maintainer's usual paths if they exist (`~/Wine/wine-11.0-dxmt-exports`, `~/Wine/wine-cx26.3-r2`, Apple's toolkit 3.0 disk image in Downloads); tests whose setting is missing are skipped.
* Changes nothing outside temporary folders, except that the D3DMetal test mounts Apple's disk image read only for a moment. Small test windows open and close by themselves.

