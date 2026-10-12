# Feasibility report (Phase 0)

The output of Phase 0. It answers the questions in `docs/APPROACH.md` section 3.1 with recorded evidence, and feeds the ADRs for the first runtime, minimum macOS version, project licence and first graphics path.

Every claim here must be reproducible. Record exact versions. A reproducible failure is a valid result.

Status: in progress.

---

## 1. Environment (P0.1)

Produced by `Scripts/check-environment.sh`. Re run it and add a new dated block whenever the machine, macOS or Xcode changes.

### Maintainer's Mac, 2026-10-12

| Item                       | Value |
| ---                        | --- |
| Mac model                  | MacBook Pro (Mac17,2) |
| Chip                       | Apple M5 |
| Architecture               | arm64 |
| Memory                     | 24 GB |
| macOS                      | macOS 26.5.1 (build 25F80) |
| Developer directory        | /Applications/Xcode.app/Contents/Developer |
| Xcode                      | Xcode 26.6 Build version 17F113 |
| Swift                      | Apple Swift version 6.3.3 (swiftlang-6.3.3.1.3 clang-2100.1.1.101) |
| Rosetta 2                  | installed |
| Homebrew                   | Homebrew 7.0.4 |
| Disk space (home volume)   | 666Gi free of 926Gi |

Notes:

* Only one test machine so far. Results from older chips (M1 to M4) and older macOS versions are needed before choosing a minimum macOS version.

---

## 2. Test fixtures (P0.3)

Built with `Scripts/build-fixtures.sh` from `TestFixtures/WindowsPrograms/`. Rebuilding gives identical hashes.

### 2026-10-12, maintainer's Mac

Toolchain: MinGW w64 14.0.0 (Homebrew `mingw-w64` 14.0.0_3), `x86_64-w64-mingw32-gcc` (GCC) 16.2.0. Target: 64 bit Windows, linked against the Universal C Runtime (UCRT).

| Fixture | SHA 256 | Windows DLLs imported |
|---|---|---|
| console-hello.exe | beed8ef931e6da359f395870f4b0954b94211e11e23ab4a83c1b3cd69225026b | KERNEL32, UCRT (`api-ms-win-crt-*`) |
| gui-window.exe | c08cc151f9c1a1ea24b3bbda7eb0687e8a4a45ed6f1a58a53e3e264e9c77e00c | KERNEL32, USER32, UCRT |
| d3d11-triangle.exe | a63521163420ae620bfd528814369f2a7c10ef6f925b018987dc0281a6fe3b06 | KERNEL32, USER32, d3d11, D3DCOMPILER_47, UCRT |

Not yet run under any runtime; that is P0.4.

Open question: many older games are 32 bit. A 32 bit build of each fixture may be needed to test that path (WoW64) once a runtime is chosen.

---

## 3. Runtime routes (P0.4)

To do. One block per route from `docs/APPROACH.md` section 3.2. Raw output lives in `Spikes/runtime-evaluation/`.

| Route | Version or commit | How obtained | Console | GUI | D3D11 | Notes |
|---|---|---|---|---|---|---|
| Upstream Wine (macOS build), default settings | wine-11.0 (`wine-stable-11.0_1-osx64`) | WineHQ macOS build from `Gcenx/macOS_Wine_builds` 11.0_1, approved in Gatekeeper by the maintainer | Pass | Pass (seen by eye) | Fail, exit 5 | Two identical runs, 2026-10-12. D3D11 failure explained below |
| Upstream Wine, `WINE_D3D_CONFIG=renderer=vulkan` | wine-11.0 (same build) | As above | Pass | Exit 0 (not watched) | Fail, exit 5 | One run, 2026-10-12. Vulkan renderer active on MoltenVK 1.4.1, still no feature level 11_0 |
| Wine from CrossOver sources | | | | | | |
| Game Porting Toolkit / D3DMetal | | | | | | |
| DXVK with MoltenVK | | | | | | |

Run with `Spikes/runtime-evaluation/run-fixtures.sh`; see its README.

### Finding: upstream Wine 11.0, default settings (2026-10-12)

* Console and GUI fixtures work, reproducibly (two runs, identical results; GUI window confirmed by eye). This meets the console and GUI part of the Phase 0 gate on the maintainer's Mac.
* The Direct3D 11 fixture cannot create a device (exit code 5). Wine logs: `wined3d_select_feature_level None of the requested D3D feature levels is supported on this GPU with the current shader backend.`
* Cause: by default Wine translates Direct3D to OpenGL, and macOS OpenGL is frozen at an old version that cannot provide Direct3D feature level 11_0.
* The build bundles MoltenVK 1.4.1 (Vulkan on Metal). With `WINE_D3D_CONFIG=renderer=vulkan`, Wine confirms `Using the Vulkan renderer` and MoltenVK sees the Apple M5 GPU (Metal 3), but the same feature level error follows and the fixture exits with code 5.
* Likely cause, not yet confirmed: Metal has no geometry shaders, which Direct3D 10 and 11 require, so MoltenVK cannot expose the Vulkan features wined3d needs for feature level 11_0. To check against Wine and MoltenVK documentation.
* Conclusion so far: upstream Wine alone does not give us Direct3D 11 on this Mac. The remaining Direct3D 11 routes from `docs/APPROACH.md` section 3.2 are DXVK with MoltenVK, Wine built from CrossOver sources, and Apple's D3DMetal (proprietary; user installed only).

### Finding: distribution and Gatekeeper (2026-10-12)

* WineHQ's macOS page points to community built packages (`Gcenx/macOS_Wine_builds` on GitHub). Latest seen: stable 11.0_1, development and staging 11.18 (25 September 2026).
* Homebrew disabled its `wine-stable`, `wine@devel` and `wine@staging` packages on 2026-09-01 with the reason `fails_gatekeeper_check`: the builds are not signed and notarised by Apple, so macOS Gatekeeper blocks them by default.
* For testing, the maintainer has to approve the build themselves in macOS (System Settings, Privacy and Security). Our tools must never strip quarantine attributes or bypass Gatekeeper for them (`CLAUDE.md` golden rule 7).
* Product impact: if the app downloads or ships Wine, those binaries must be signed and notarised by us, or users face the same block. This needs an ADR before Phase 1 runtime work (affects FR-RT-06).

---

## 4. Steam client (P0.5)

To do. Does the Windows Steam client start and reach its login screen? Do not log in during automated runs.

---

## 5. Prior art (P0.6)

To do. For each project: status, licence, approach, lessons.

---

## 6. Licences (P0.7)

To do. Summary only; the inventory lives in `THIRD_PARTY.md`.

---

## 7. Conclusions and proposed ADRs (P0.8)

To do once sections 1 to 6 have evidence.
