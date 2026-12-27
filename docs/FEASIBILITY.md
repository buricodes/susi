# Feasibility report (Phase 0)

The output of Phase 0. It answers the questions in `docs/APPROACH.md` section 3.1 with recorded evidence, and feeds the ADRs for the first runtime, minimum macOS version, project licence and first graphics path.

Every claim here must be reproducible. Record exact versions. A reproducible failure is a valid result.

Status: Phase 0 complete, 2026-10-12.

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
| console-hello.exe | bf6a00e61814f78f20c87448873a80b27c66fd0027815f953be86e600be2b8f1 | KERNEL32, UCRT (`api-ms-win-crt-*`) |
| gui-window.exe | ce7b5a2f5c4f74f108676fce7d40d93fa0c24014b13e876f42c3856e131ecd85 | KERNEL32, USER32, UCRT |
| d3d11-triangle.exe | 39af83ab8bc3c8e70547aa8d6e812bd1c34805aa21b9586267a6a8aa40dfb65f | KERNEL32, USER32, d3d11, D3DCOMPILER_47, UCRT |

`fixture-installer.exe` was added in Phase 1 (P1.10); the other hashes are unchanged by it.

Rebuilt at 20:40 after the exit codes were renumbered to avoid 1 to 9, which Windows itself uses (3 is `abort()`). The first build's hashes were `beed8ef9…` (console), `c08cc151…` (GUI) and `a6352116…` (D3D11); runs before 20:40 used those builds and the old codes.

### 2026-10-14, input, audio and window fixtures (P2.8)

Same toolchain. `audio-tone`, `controller-input` and `window-modes` added; `fixture.c` gained `fixture_report`, so the programs built from it changed too.

| Fixture | SHA 256 |
|---|---|
| audio-tone.exe | c4532898730959ac843c911bc4fd8b1cc5530bc0e33effd1e69d39cae0089f63 |
| controller-input.exe | 8ab9dea76cdcf1127469a300953e245c7495d10c860af76ef84e95d4e3ee8526 |
| window-modes.exe | b04a99aef7aad2abf1c7a9474cbd92c366f5e80fd8f69256159183858c64e414 |
| gui-window.exe | 8df5a16b3e078eb328081e2a557251d3978f57bc1ea46cc2c0f4315abf417229 |
| d3d11-triangle.exe | d5aa449bdae35916f744da6ec79a4d945c4a3d47a9e20fa911f106c41c99bdf4 |
| console-hello.exe | bf6a00e61814f78f20c87448873a80b27c66fd0027815f953be86e600be2b8f1 (unchanged) |
| fixture-installer.exe | 69a4a566c1ef397c62c99db01d34ebf422bddceef257ae93c933428b82725f71 |

Run with our build (`wine-11.0-dxmt-exports`): all seven pass. The tone played, every window change took effect, and 150 display modes were listed (current 1080 x 1920, a rotated display). `controller-input` passed with no controller attached, so XInput works but controller input itself is untested.

Controller approach (PRD OQ-07), current finding: our build has no SDL, so controllers reach games through Wine's own route, `winebus.sys` with its macOS IOHID backend, then Wine's `xinput1_4`. Whether a real controller works is to be checked with the maintainer's hardware; if it does not, building Wine with SDL 2 is the next step, which needs a dependency decision.

Open question: many older games are 32 bit. A 32 bit build of each fixture may be needed to test that path (WoW64) once a runtime is chosen.

---

## 3. Runtime routes (P0.4)

To do. One block per route from `docs/APPROACH.md` section 3.2. Raw output lives in `Spikes/runtime-evaluation/`.

| Route | Version or commit | How obtained | Console | GUI | D3D11 | Notes |
|---|---|---|---|---|---|---|
| Upstream Wine (macOS build), default settings | wine-11.0 (`wine-stable-11.0_1-osx64`) | WineHQ macOS build from `Gcenx/macOS_Wine_builds` 11.0_1, approved in Gatekeeper by the maintainer | Pass | Pass (seen by eye) | Fail, exit 5 | Two identical runs, 2026-10-12. D3D11 failure explained below |
| Upstream Wine, `WINE_D3D_CONFIG=renderer=vulkan` | wine-11.0 (same build) | As above | Pass | Exit 0 (not watched) | Fail, exit 5 | One run, 2026-10-12. Vulkan renderer active on MoltenVK 1.4.1, still no feature level 11_0 |
| Upstream Wine plus DXMT v0.80 | wine-11.0 with DXMT v0.80 (`dxmt-v0.80-builtin`, SHA 256 `8f260e36…`) copied into a separate Wine app | As above, DXMT from its GitHub release | Pass | Exit 0 (not watched) | Fail, abort (exit 3) | Two runs, 2026-10-12. DXMT reaches feature level 11_0 but cannot create its Metal view |
| Wine from CrossOver sources: Sikarugir engine WineCX 24.0.7 plus DXMT v0.80 | wine-9.0 (SikarugirCX 24.0.7) | Sikarugir `Engines` release v1.0, `WS12WineCX24.0.7_7` | Fail | Fail | Fail | Not self contained: `wineserver` needs `libinotify.0.dylib` from Sikarugir's app wrapper. Abandoned |
| Wine from CrossOver sources | | | | | | |
| Game Porting Toolkit / D3DMetal | | | | | | |
| **Our own Wine build** (`Spikes/wine-build/`): Wine 11.0 plus patch 0001, plus DXMT v0.80 | wine-11.0, built 2026-10-12 | Built from WineHQ source with `build-wine.sh`, DXMT added with `install-dxmt.sh` | Pass | Exit 0 (not watched) | **Pass**: exit 0, triangle seen by the maintainer and described as clean | First route where the Direct3D 11 fixture creates a device, compiles shaders and presents frames. Without DXMT the same build gives exit 13, like the WineHQ build |
| DXVK with MoltenVK | | | | | | |

Run with `Spikes/runtime-evaluation/run-fixtures.sh`; see its README.

### Finding: upstream Wine 11.0, default settings (2026-10-12)

* Console and GUI fixtures work, reproducibly (two runs, identical results; GUI window confirmed by eye). This meets the console and GUI part of the Phase 0 gate on the maintainer's Mac.
* The Direct3D 11 fixture cannot create a device (exit code 5). Wine logs: `wined3d_select_feature_level None of the requested D3D feature levels is supported on this GPU with the current shader backend.`
* Cause: by default Wine translates Direct3D to OpenGL, and macOS OpenGL is frozen at an old version that cannot provide Direct3D feature level 11_0.
* The build bundles MoltenVK 1.4.1 (Vulkan on Metal). With `WINE_D3D_CONFIG=renderer=vulkan`, Wine confirms `Using the Vulkan renderer` and MoltenVK sees the Apple M5 GPU (Metal 3), but the same feature level error follows and the fixture exits with code 5.
* Cause, checked against source code (section 5.2):
  * Vulkan renderer: wined3d requires Vulkan features MoltenVK does not provide, including geometry shaders and pipeline statistics queries, so it cannot reach even feature level 10_0.
  * OpenGL renderer: Shader Model 5 needs OpenGL 4.2 to 4.5 features, and macOS stops at OpenGL 4.1, so feature level 11_0 is out of reach. Geometry shaders are not the blocker here.
* Conclusion so far: upstream Wine alone does not give us Direct3D 11 on this Mac. The realistic Direct3D 11 routes are DXMT (not yet in `docs/APPROACH.md` section 3.2), Apple's D3DMetal (proprietary; user installed only) and DXVK with MoltenVK (stale on macOS). See section 5.

### Finding: DXMT (2026-10-12)

* With DXMT v0.80 added to the WineHQ 11.0 build, Direct3D 11 works up to the swap chain: the log shows `Using feature level D3D_FEATURE_LEVEL_11_0` and `Maximum supported feature level: D3D_FEATURE_LEVEL_11_1`. This is the first route to reach feature level 11_0 on this Mac.
* It then aborts with `Failed to create metal view, it seems like your Wine has no exported symbols needed by DXMT.` DXMT looks these functions up in Wine's Mac driver (`winemac.so`) at run time. WineHQ builds hide them; CrossOver based builds export them. The WineHQ build's `winemac.so` exports only its two Wine entry points.
* No current, self contained, prebuilt Wine with those exports was found: Gcenx no longer publishes CrossOver based builds, and Sikarugir's engines need Sikarugir's wrapper.
* Next step options: build Wine ourselves (upstream 11.x with the small export change DXMT documents, or CrossOver's published source). Building our own runtime is likely needed anyway, because shipped runtimes must be signed and notarised by us.

### Finding: our own Wine build with DXMT (2026-10-12)

* Building Wine 11.0 ourselves with a small patch (`Spikes/wine-build/patches/0001-*`) lets DXMT run. The Direct3D 11 fixture exits with 0, meaning a feature level 11_0 device was created, shaders compiled and frames presented. The maintainer saw the window show the triangle and described it as clean, so the Direct3D 11 fixture passes on this route.
* Two Wine 11 differences from CrossOver had to be bridged:
  1. DXMT expects CrossOver's older window data layout; the patch hands it a copy in that layout.
  2. Wine 11 only creates a window's drawable client view when a graphics surface (Vulkan or OpenGL) is made for it; the patch creates one with Wine's own `macdrv_client_surface_create` when it is missing.
* Reproducible: a clean rebuild from scratch (8 minutes on the M5) followed by the same tests gave the same results, and the maintainer saw the triangle again.
* Known limitation, acceptable for a spike: the client surface created for DXMT is never released, so a small amount of memory leaks per window until the window is destroyed.
* This is a strong candidate for the first runtime ADR: upstream Wine plus a small, documented patch plus DXMT. The patch should be offered upstream to Wine or DXMT rather than carried forever.

### Finding: distribution and Gatekeeper (2026-10-12)

* WineHQ's macOS page points to community built packages (`Gcenx/macOS_Wine_builds` on GitHub). Latest seen: stable 11.0_1, development and staging 11.18 (25 September 2026).
* Homebrew disabled its `wine-stable`, `wine@devel` and `wine@staging` packages on 2026-09-01 with the reason `fails_gatekeeper_check`: the builds are not signed and notarised by Apple, so macOS Gatekeeper blocks them by default.
* For testing, the maintainer has to approve the build themselves in macOS (System Settings, Privacy and Security). Our tools must never strip quarantine attributes or bypass Gatekeeper for them (`CLAUDE.md` golden rule 7).
* Product impact: if the app downloads or ships Wine, those binaries must be signed and notarised by us, or users face the same block. This needs an ADR before Phase 1 runtime work (affects FR-RT-06).

---

## 4. Steam client (P0.5)

Tested with `Spikes/steam-client/run-steam.sh` on the WineHQ 11.0 build (our own build lacks GnuTLS, which Steam's downloads need). Fresh prefix each run; nobody logged in.

| Run | Install | Self update | Login window created | Login window rendered |
|---|---|---|---|---|
| Default settings | Silent install succeeded | Two updates: 32 bit client, then 64 bit client (about 570 MB in total); downloads work | Yes: `SP DesktopLoginWindow`, titled "Sign in to", 700 × 440 | **No, black.** Seen by the maintainer (screenshot, 2026-10-12 21:28) |
| `-cef-disable-gpu -cef-disable-gpu-compositing` | Succeeded | Succeeded | Yes | **No, black.** First run not watched; repeated and seen by the maintainer |

Findings:

* Steam's built in browser (CEF, Chrome 126) starts with five or six processes. It disables GPU acceleration on its own ("runtime detect"), logs `Requested GLES version (3.0) is greater than max supported (2, 0)` and `Browser requested transparent background, but it is not supported`.
* The login window is created and shown, but draws black with default settings. Likely areas: software compositing output or the transparent window the login screen asks for. Not yet diagnosed.
* Steam now updates itself to a 64 bit client, so 32 bit support in Wine is less of a blocker for Steam itself.
* Disabling the browser's GPU features makes no difference, so the cause is not GPU acceleration. Next lead for Phase 3: the transparent window the login screen requests, which Wine's Mac driver reports it cannot provide.

Phase 3 (Steam integration) stays contingent on getting the login window to render.

### Phase 3 re validation (P3.1), 2026-10-14

* **Cause found and fixed.** Steam's web helper draws in a separate GPU process, and Wine's Mac driver cannot draw into another process's window. With `--in-process-gpu` the sign in page renders; the maintainer saw it. Steam ignores `-cef-in-process-gpu`, so our Wine adds the flag when it starts `steamwebhelper.exe` (patch 0003, `Spikes/wine-build/README.md`). The Phase 0 transparency lead was not the cause.
* **Open problem, not reproducible on demand:** Steam's 32 bit bootstrapper crashed in 3 of the first 5 first updates on 2026-10-14 (`virtual_setup_exception nested exception on signal stack`, once an unhandled page fault at `7BF11139`), while downloads were slow; 12 later runs, with and without patch 0003, did not crash. Restarting Steam always continued the download. The app's Steam setup (P3.2) must therefore watch the bootstrap log and restart Steam when the update stops moving or Wine reports this crash.
* Details in `Spikes/steam-client/README.md`.

---

## 5. Prior art (P0.6)

Researched 2026-10-12 from primary sources where possible (project repositories, release notes, vendor sites). Repository status, licence and DXMT's licence change were rechecked directly on GitHub. Anything marked **unconfirmed** needs checking before it is relied on.

### 5.1 Existing macOS frontends

| Project | Status | Licence | Graphics for Direct3D 11 | Lesson for us |
|---|---|---|---|---|
| [CrossOver](https://www.codeweavers.com/crossover/changelog) (CodeWeavers) | Commercial, active. 26.3.0 (July 2026), based on Wine 11.0 | Proprietary product; Wine source published, mostly LGPL/GPL ([source](https://www.codeweavers.com/crossover/source)) | DXMT (since 25.0, March 2025), D3DMetal (since 23.5, 2023), DXVK with MoltenVK | The proven recipe is Wine plus an extra graphics layer, chosen per game |
| [Whisky](https://github.com/Whisky-App/Whisky) | **Archived** May 2025 | GPL 3.0 | D3DMetal, DXVK macOS, on CrossOver 22.1.1 Wine | Ended by sole maintainer burnout, a frozen Wine base and no contribution upstream. Maintainer called it harmful to Wine on Mac ([heise, April 2025](https://www.heise.de/en/news/Damages-Wine-on-the-Mac-Open-source-tool-Whisky-stops-further-development-10355657.html)) |
| [frankea/Whisky](https://github.com/frankea/Whisky) | Active fork, v3.0.1 | GPL 3.0 | DXMT first, DXVK fallback; Wine 11.0; macOS 15 or later | Someone revived it on current Wine with DXMT |
| [Sikarugir](https://github.com/Sikarugir-App/Sikarugir) (formerly Kegworks, Wineskin) | Active | Mixed; no single licence declared | DXMT default for Direct3D 10 and 11, D3DMetal and DXVK as options, wined3d for very old games | Per game renderer choice with DXMT as default is the norm |
| [Heroic Games Launcher](https://github.com/Heroic-Games-Launcher/HeroicGamesLauncher) | Active, 2.22.3 (September 2026) | GPL 3.0 | Uses CrossOver or Gcenx Wine builds; DXMT support since 2.19 | Even a large project leans on CrossOver on Mac and has scaled back its own Wine management there |
| [Mythic](https://github.com/MythicApp/Mythic) | Active | GPL 3.0 | Built around Apple's Game Porting Toolkit | Native Swift app, the closest in spirit to ours; worth studying in detail |

### 5.2 Direct3D translation layers

| Layer | What it does | Licence | Status on macOS | Can an open source app ship it? |
|---|---|---|---|---|
| wined3d (part of Wine) | Direct3D to OpenGL or Vulkan | LGPL | Works for old games; cannot reach Direct3D 11 feature level 11_0 on macOS (section 3) | Yes |
| [DXMT](https://github.com/3Shain/dxmt) | Direct3D 10 and 11 straight to Metal | MIT up to v0.80; LGPL 2.1 for later code (rechecked: `LICENSE` and v0.80 release notes). Copyright line reads "Feifan He for CodeWeavers" | Active, v0.80 (April 2026), shipped in CrossOver | Yes, under LGPL terms (publish source) |
| [DXVK macOS](https://github.com/Gcenx/DXVK-macOS) | Direct3D 10 and 11 to Vulkan, run on Metal through MoltenVK | zlib | Frozen at 1.10.3 (2023). Current DXVK needs Vulkan features MoltenVK lacks | Yes, but stale |
| [Apple D3DMetal](https://developer.apple.com/games/game-porting-toolkit/) (Game Porting Toolkit) | Direct3D 11 and 12 to Metal | Apple proprietary. Redistribution terms unclear even to other developers ([UTM asked Apple, August 2026](https://developer.apple.com/forums/thread/841547)) | Game Porting Toolkit 4 announced June 2026; CrossOver ships D3DMetal 3.0 | **No.** At most, users download it from Apple themselves |
| vkd3d (part of Wine) | Direct3D 12 to Vulkan | LGPL | Works with MoltenVK in principle; CrossOver ships it | Yes |
| [MoltenVK](https://github.com/KhronosGroup/MoltenVK) | Vulkan on Metal | Apache 2.0 | Active, 1.4.2. No geometry shaders, transform feedback or pipeline statistics queries | Yes |

Unconfirmed: whether DXMT works with the WineHQ macOS build we tested. Its guide says self built Wine needs a small patch to `winemac.drv`, while CrossOver's published Wine source works as is ([guide](https://github.com/3Shain/dxmt/wiki/DXMT-Installation-Guide-for-Geeks)).

### 5.3 Platform risks

* **Rosetta 2.** Every Wine build we can use today is Intel code running under Rosetta 2. Apple has said Rosetta 2 stays fully available through macOS 27, and from macOS 28 (due 2027) only a reduced version remains, aimed at older games. Seen in news reports only; Apple's own wording is unconfirmed ([report](https://thenote.app/post/en/apple-to-phase-out-rosetta-2-starting-with-macos-28-as-intel-era-ends-bq8cly9ksg)). CodeWeavers says it is working on a native ARM64 build ([blog, June 2026](https://www.codeweavers.com/blog/orudge/2026/6/19/portjump-update-upcoming-changes-to-macos-support-for-intel-based-applications)).
* **32 bit games.** CrossOver 27 (announced June 2026) drops separate 32 bit bottles and runs 32 bit programs inside 64 bit ones. Whether 27 has shipped is unconfirmed.
* **Signing.** Unsigned Wine builds are blocked by Gatekeeper (section 3).

### 5.4 Lessons for this project

1. **Graphics.** Direct3D 11 on Apple Silicon comes from DXMT or D3DMetal, not from plain Wine. DXMT is the only open source, actively developed option we could ship.
2. **Sustainability.** Track current Wine, contribute fixes upstream, avoid depending on one maintainer, and position the project as complementary to CrossOver rather than a free copy of it.
3. **Time horizon.** Plan for the Rosetta 2 change in 2027 and for 64 bit only prefixes from the start.

---

## 6. Licences (P0.7)

Engineering review on 2026-10-12, reading each component's own licence file. Not legal advice; a qualified review is still needed before any release (`docs/LICENSING.md`). Full inventory in `THIRD_PARTY.md`.

| Component | Licence | What it means if we ship it |
|---|---|---|
| Wine | LGPL 2.1 or later | Publish the exact source and our patches for every release; users may replace it |
| DXMT v0.80 | MIT | Keep the copyright notice |
| DXMT after v0.80 | LGPL 2.1 or later | Same obligations as Wine |
| FreeType | FreeType Licence or GPL 2.0 (our choice) | Choose the FreeType Licence: notice and credit in documentation |
| MoltenVK | Apache 2.0 | Notice; keep licence text |
| DXVK macOS | zlib | Notice recommended; very permissive |
| vkd3d | LGPL 2.1 or later | Same as Wine |
| D3DMetal | Apple proprietary | **Cannot ship.** Optional, user installed only |
| Build tools (MinGW w64, Bison) | Various, not shipped | No obligations for the app itself |

Implications for the project licence (input to the licence ADR):

* Everything we would ship is compatible with a permissive project licence (MIT or Apache 2.0), because LGPL components are separate libraries that users can replace, and our app talks to Wine as a separate program.
* If we ship our own Wine builds, we take on the LGPL source publication duty for those builds: publish the Wine source, our patches and the build scripts for each release. `Spikes/wine-build/` already keeps patches and a reproducible build script, which is most of that work.
* DXMT's move to LGPL means pinning to v0.80 (MIT) is not a long term option; plan for LGPL obligations either way.

---

## 7. Conclusions and decisions (P0.8)

Answers to the questions in `docs/APPROACH.md` section 3.1, on the maintainer's M5 Mac with macOS 26.5.1:

| Question | Answer |
|---|---|
| Which runtime options work, and how are they obtained? | WineHQ's macOS build (unsigned, community built) and our own build of WineHQ source. No current self contained CrossOver based build exists |
| Console program? GUI program? | **Yes**, reproducibly, on every Wine build tested |
| Direct3D 11? | **Yes** with our own Wine build plus DXMT (triangle seen twice). Not possible with plain Wine on macOS |
| Direct3D 12? | Not tested; no open route proven on macOS (D3DMetal only) |
| Requirements | Rosetta 2, Xcode, MinGW w64 and Bison to build. Runtime requires Rosetta 2, which Apple reduces from macOS 28 (2027) |
| Licences | Section 6: everything we would ship is redistributable; D3DMetal is not |
| Steam client login screen? | Installs, updates and opens its login window, but the window draws black: **not usable yet** |
| Prior art | Section 5 |

Phase 0 gate (`docs/ROADMAP.md`):

* At least one runtime route runs the console and GUI fixtures reproducibly on target hardware: **met**.
* Licence implications documented: **met** (section 6, `THIRD_PARTY.md`).
* ADRs accepted: **met**. ADR 0005 (runtime), 0006 (minimum macOS 15), 0007 (Apache 2.0) and 0008 (DXMT graphics), all accepted on 2026-10-12.

Carried into later phases:

* Phase 1: harden the Wine build (fix the patch 0001 leak, add GnuTLS and Vulkan, move from `Spikes/` to `Scripts/` with CI). Add `dxmt` to the profile schema's `graphics.backend` values (needs approval).
* Before relying on ADR 0006: test on a macOS 15 machine and an older chip.
* Phase 3: Steam is blocked on the black login window.
