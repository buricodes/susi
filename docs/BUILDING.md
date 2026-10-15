# Building from source

Everything needed to build, test and run the app on a fresh Mac (roadmap item P1.11; FR-DOC-02). Every command was run on the maintainer's Mac on 2026-10-12 (M5, macOS 26.5.1, Xcode 26.6).

Nothing here needs `sudo`, a paid product or a cloud service.

---

## 1. What you need

| Requirement | Why | How to check |
|---|---|---|
| Apple Silicon Mac, macOS 15 or later | Supported platform (ADR 0006) | Apple menu, About This Mac |
| Xcode 16 or later | Swift 6 compiler, swift-format | `xcodebuild -version` |
| Rosetta 2 | Wine is Intel code | `arch -x86_64 /usr/bin/true && echo ok` |
| Homebrew | Installs SwiftLint and the Wine build tools | `brew --version` |

Install Rosetta 2 if the check fails:

```bash
softwareupdate --install-rosetta
```

`Scripts/check-environment.sh` prints all of this in one table.

---

## 2. Build and test the app

```bash
git clone <repository URL>
cd <repository folder>
make bootstrap   # checks Xcode and swift-format, installs SwiftLint if missing
make build       # builds every package and the app
make test        # runs the unit tests (about 170, under a minute)
make lint        # formatting and style; any warning fails
make run         # builds build/Susi.app and opens it
```

To work in Xcode, open `App/Package.swift` and press Run, or open any package's `Package.swift` to work on that package and its tests (ADR 0009).

The app runs at this point, but it needs a Wine runtime before it can launch anything (section 4).

---

## 3. Build the Windows test programs

The test programs in `TestFixtures/WindowsPrograms/` are cross compiled with MinGW w64.

```bash
brew install mingw-w64 vulkan-headers
make fixtures
```

This writes every test program (`console-hello.exe`, `d3d11-triangle.exe`, `vulkan-clear.exe` and the others listed in `TestFixtures/README.md`) to `TestFixtures/WindowsPrograms/build/` and prints their SHA 256 hashes. Builds are reproducible: the same source and toolchain give the same hashes.

---

## 4. Build the Wine runtime

The app uses our own build of Wine 11.0 with three small patches, MoltenVK for Vulkan and DXMT for Direct3D 11 (ADR 0005, ADR 0008, ADR 0013). The scripts live in `Spikes/wine-build/` and are explained in its README.

```bash
brew install bison mingw-w64
Spikes/wine-build/build-wine.sh ~/Wine/build ~/Wine/wine-11.0-dxmt-exports
Spikes/wine-build/install-dxmt.sh ~/Wine/wine-11.0-dxmt-exports ~/Wine/build
```

* The first command downloads the pinned sources of Wine and the libraries it needs, plus MoltenVK, checks their checksums, and builds them. It took about 15 minutes on an M5.
* The second downloads DXMT v0.80, checks its checksum and copies it into the build.
* Downloads are kept in `~/Wine/build`, so rebuilding does not download again.

The app looks for Wine in `~/Wine` and `~/Library/Application Support/dev.susi.app/Runtimes` by default; other folders can be added in Settings.

---

## 5. Check everything works

### In the app

1. `make run`.
2. **Runtimes:** select `wine-11.0-dxmt-exports` and choose **Use This Runtime for Games**.
3. **Library**, **Add Game**: choose `TestFixtures/WindowsPrograms/build/d3d11-triangle.exe` and add it.
4. **Play.** The first launch sets up a Windows environment (about 15 seconds), then a red, green and blue triangle shows for 10 seconds and the game closes by itself with status **Closed**.
5. **Diagnostics** shows the launch and the end of its logs.

To try the installer flow, choose **Run an installer** in Add Game and pick `fixture-installer.exe`; it installs a small program into the new environment, which is then added and can be played.

### With tests that use real Wine

These run only when `RUNTIMEKIT_WINE` points at a Wine installation, so `make test` never depends on what is installed:

```bash
export RUNTIMEKIT_WINE="$HOME/Wine/wine-11.0-dxmt-exports"
swift test --package-path Packages/RuntimeKit --filter InstalledWineTests
swift test --package-path Packages/PrefixKit --filter RealPrefixTests
swift test --package-path Packages/LaunchKit --filter 'RealLaunchTests|RealInstallTests'
```

### The Phase 0 feasibility checks

```bash
make spike-wine WINE="$HOME/Wine/wine-11.0-dxmt-exports/bin/wine" LABEL=my-check
```

See `Spikes/runtime-evaluation/README.md` for reading the results.

---

## 6. Troubleshooting

| Problem | Cause and fix |
|---|---|
| A Wine build from the internet does nothing, or the app says macOS stopped Wine | Gatekeeper has not approved it. Open System Settings, Privacy & Security, and choose Open Anyway. The project never bypasses Gatekeeper for you (`SECURITY.md` T9). Builds made with `build-wine.sh` on your own Mac are not quarantined |
| The triangle closes with error code 3 | The selected Wine cannot run DXMT, usually because it lacks patch 0001. Select `wine-11.0-dxmt-exports` on the Runtimes screen |
| A slow "updating" window appears on first Play after switching runtimes | Wine updating the game's environment for the new build. The app now does this before starting the game and shows "Updating Windows environment…"; it happens once |
| `cannot find '<type>' in scope` after adding a file to a package another package depends on | A stale Swift Package Manager cache. Delete the dependent package's `.build` folder, or run `make clean`, then build again |
| `make lint` fails on a long line or a comment | The rules in `docs/CODING_STANDARDS.md` are enforced; `make format` fixes formatting, other issues need a code change |

---

## 7. Where things live

| What | Where |
|---|---|
| App state (library, settings) | `~/Library/Application Support/dev.susi.app/State/` |
| Windows environments (prefixes) | `~/Library/Application Support/dev.susi.app/Prefixes/<game id>/` |
| Launch and install logs | `~/Library/Application Support/dev.susi.app/Logs/<game id>/<time>/` |
| Built app | `build/Susi.app` |
| Built test programs | `TestFixtures/WindowsPrograms/build/` |

`dev.susi.app` and `Susi` are working names until the project is named.
