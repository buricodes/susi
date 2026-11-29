# Third Party Components

Every third party component that the project depends on, builds, downloads or integrates with must appear here before it is merged. Keep this file accurate; it feeds the notices shipped with the app.

| Component | Version or commit | Licence | How used (linked, bundled, downloaded at runtime, user installed) | Redistribution confirmed | Notice required | Source link | Added in |
|---|---|---|---|---|---|---|---|
| _example: Wine_ | _x.y_ | _LGPL 2.1 or later_ | _downloaded at runtime_ | _pending review_ | _yes_ | _url_ | _PR #_ |
| Wine (spike only) | 11.0, plus patch `Spikes/wine-build/patches/0001-*` | LGPL 2.1 or later (checked: `LICENSE` in the 11.0 source) | Built from source in `Spikes/wine-build/`, not shipped | pending review | yes, if ever shipped (source and patches must be published) | https://dl.winehq.org/wine/source/11.0/ | P0.4 |
| CrossOver source (spike only) | 26.3.0 (`crossover-sources-26.3.0.tar.gz`, SHA 256 `ac99c8ca…`, pinned in `build-wine.sh`), plus patches 0003 and 0004 | LGPL 2.1 or later, as published by CodeWeavers (`LICENSE`, `COPYING.LIB` in its `wine` folder) | Built from source into `wine-cx26.3-vulkan`, the runtime packed by `package-runtime.sh` (ADR 0014, 0018) | pending review: shipping it means publishing this source and the patches beside each release | yes: `share/susi/licenses` in builds from 2026-10-18 on | https://media.codeweavers.com/pub/crossover/source/ | |
| FreeType (spike only) | 2.14.3 | Dual: FreeType Licence or GPL 2.0, user's choice (checked in `LICENSE.TXT` of the 2.14.3 source) | Built from source for the Wine build, not shipped | pending review | yes, if ever shipped | https://freetype.org/ | P0.4 |
| GnuTLS (spike only) | 3.8.13, with its included libtasn1 and libunistring | LGPL 2.1 or later (GnuTLS, libtasn1); LGPL 3.0 or later or GPL 2.0 or later (libunistring) (pending review) | Built from source for the Wine build so Windows encryption works; inside our Wine build, not shipped yet | pending review | yes, if ever shipped | https://www.gnutls.org/ | P2 |
| Nettle (spike only) | 3.10.2 | LGPL 3.0 or later or GPL 2.0 or later (pending review) | Built from source as a GnuTLS dependency | pending review | yes, if ever shipped | https://www.lysator.liu.se/~nisse/nettle/ | P2 |
| GMP (spike only) | 6.3.0 | LGPL 3.0 or later or GPL 2.0 or later (pending review) | Built from source as a Nettle dependency | pending review | yes, if ever shipped | https://gmplib.org/ | P2 |
| libinotify-kqueue (spike only) | 20240724 (`libinotify-20240724.tar.gz`, SHA 256 `5cc3fb7a…`, pinned in `build-wine.sh`) | MIT (checked: `LICENSE` in the release archive) | Built from source for the Wine build so Wine's server can watch folders on macOS (Epic Games Launcher installs, ADR 0024); `libinotify.0.dylib` sits beside Wine's libraries; licence copied as `share/susi/licenses/libinotify-LICENSE`; not shipped yet. Approved by the maintainer on 2026-11-01 | yes (MIT) | yes | https://github.com/libinotify-kqueue/libinotify-kqueue | ADR 0024 |
| MoltenVK (spike only) | 1.4.2 (`MoltenVK-macos.tar`, SHA 256 `f95765a6…`, pinned in `build-wine.sh`) | Apache 2.0 (checked: `LICENSE` in the release archive) | Official release downloaded by the Wine build; its Intel part is placed beside Wine's libraries so Wine's Vulkan runs on Metal; licence copied as `lib/MoltenVK-LICENSE`; not shipped yet. Approved by the maintainer on 2026-10-15 (ADR 0013) | yes (Apache 2.0) | yes | https://github.com/KhronosGroup/MoltenVK | Vulkan |
| MoltenVK, CodeWeavers' fork (spike only) | 1.2.10 as published in `sources/moltenvk` of the CrossOver 26.3.0 source (pinned in `build-wine.sh`), with its `External/SPIRV-Cross` and MoltenVK's dependencies (cereal, Vulkan-Headers, Vulkan-Tools, Volk, glslang) at the commits in its `ExternalRevisions` | Apache 2.0 (checked: `LICENSE` in `sources/moltenvk`); SPIRV-Cross Apache 2.0; glslang BSD 3 clause and others (pending review) | Built from source by `build-wine.sh … crossover` instead of Khronos' release; its Intel part sits beside Wine's libraries; licence copied as `lib/MoltenVK-LICENSE`; not shipped yet. Approved by the maintainer on 2026-10-25 (ADR 0021) | yes (Apache 2.0), pending review of the bundled dependencies | yes | https://media.codeweavers.com/pub/crossover/source/ | ADR 0021 |
| GLib (spike only) | 2.78.0 as published in `sources/glib` of the runtime's pinned source archive (`build-wine.sh`) | LGPL 2.1 or later (checked: `COPYING` in `sources/glib`) | Built from source by `build-wine.sh … crossover` (`video.sh`) as GStreamer's base library; its libraries sit beside Wine's; licence copied as `share/susi/licenses/glib-COPYING`; not shipped yet. ADR 0026 | yes, with source obligations | yes | the runtime's pinned source archive | ADR 0026 |
| GStreamer (spike only) | 1.24.4 as published in `sources/gstreamer` of the runtime's pinned source archive; only the core and the plugins listed in `video.sh` (no FFmpeg, no GPL plugins; H.264 and AAC are decoded by macOS's own VideoToolbox and AudioToolbox) | LGPL 2.1 or later (checked: `COPYING` in `gstreamer`, `gst-plugins-base`, `-good`, `-bad` and `-ugly`) | Built from source by `build-wine.sh … crossover` so Wine's Media Foundation and DirectShow can play videos in games; libraries beside Wine's, plugins in `lib/gstreamer-1.0`; licence copied as `share/susi/licenses/gstreamer-COPYING`; not shipped yet. ADR 0026 | yes, with source obligations | yes | the runtime's pinned source archive | ADR 0026 |
| PCRE2, libffi, proxy-libintl, gvdb (spike only) | libffi 3.4.6 (`libffi-3.4.6.tar.gz`, SHA 256 `b0dea9df…`, pinned in `build-wine.sh`); PCRE2 10.42 (tarball hash pinned in GLib's `subprojects/pcre2.wrap`), gvdb (commit pinned in `gvdb.wrap`) and proxy-libintl (tag 0.4 in `proxy-libintl.wrap`), downloaded by Meson | PCRE2: BSD (checked: `LICENCE`); libffi: MIT (checked: `LICENSE`); proxy-libintl: LGPL 2.0 or later (checked: `COPYING`); gvdb: LGPL 2.1 or later (pending review) | Built as parts of GLib; licences copied into `share/susi/licenses`; not shipped yet. ADR 0026 | yes | yes | GLib's `subprojects` folder | ADR 0026 |
| DXMT (spike only) | v0.80 | MIT (checked: `LICENSE` at tag v0.80). Later releases are LGPL 2.1 or later | Downloaded release copied into test Wine builds, not shipped | pending review | yes, if ever shipped | https://github.com/3Shain/dxmt | P0.4 |

## Downloaded at the user's request (never stored in the repository or shipped)

| Component | Version | Licence | How used | Redistribution | Source |
|---|---|---|---|---|---|
| Steam client for Windows (`SteamSetup.exe`, then Steam's own updates) | Whatever Valve publishes; hash recorded, not pinned (ADR 0011) | Valve's Steam Subscriber Agreement (proprietary) | Downloaded from `cdn.fastly.steamstatic.com` over HTTPS when the user chooses Set Up Steam, installed into the app's Steam prefix; Steam updates itself | Not redistributed by us | https://store.steampowered.com/about/ |
| Wine Mono | 10.4.1 (`wine-mono-10.4.1-x86.msi`, SHA 256 `071f4b28…`, pinned in `WindowsComponent.swift`) | Mostly MIT and LGPL, with a few other open source licences for parts (checked: `COPYING` at tag `wine-mono-10.4.1`) | Downloaded from `dl.winehq.org` only when .NET support is turned on for a game or for Steam, installed into that prefix with Wine's `msiexec`. Approved by the maintainer on 2026-10-15 | Not redistributed by us | https://gitlab.winehq.org/mono/wine-mono |
| Microsoft Visual C++ Redistributable 2015 to 2022, x64 and x86 | Files published by Microsoft on 2026-10-07 (SHA 256 `cc0ff0eb…` x64, `0c09f261…` x86, pinned in `WindowsComponent.swift`) | Microsoft software licence terms shown by the installer (proprietary) | Downloaded from `download.visualstudio.microsoft.com` only when the user turns on Microsoft Visual C++ Runtime for a game, checked against the pinned SHA 256, cached in the app's `Downloads` folder and installed into that game's prefix. Approved by the maintainer on 2026-10-14 | Not redistributed by us; each user gets it from Microsoft | https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist |

## Candidate components (not used yet)

Licences checked against each project's own licence file on 2026-10-12 (engineering review, not legal advice; see `docs/LICENSING.md`).

| Component | Licence (as checked) | Source checked | Can an open source app ship it? |
|---|---|---|---|
| vkd3d | LGPL 2.1 or later | `COPYING` in wine/vkd3d (WineHQ GitLab) | Yes, with source obligations |
| vkd3d-proton | LGPL 2.1 | `LICENSE` in HansKristian-Work/vkd3d-proton | Yes, with source obligations; not viable on MoltenVK today |
| DXVK macOS | zlib/libpng | `LICENSE` in Gcenx/DXVK-macOS | Yes, with notice |
| DXMT after v0.80 | LGPL 2.1 or later, copyright "Feifan He for CodeWeavers" | `LICENSE` on DXMT `main` | Yes, with source obligations |
| Apple D3DMetal (Game Porting Toolkit) | Apple proprietary. Checked 2026-10-15 in the evaluation environment 4.0 beta 3 `License.rtf` (EA18380): personal use on Apple hardware to develop, test or evaluate games; non-commercial distribution of the framework or redistributables allowed | `License.rtf` in Apple's download (by the maintainer) | Possibly non-commercially, but Susi keeps it user installed and optional only (`docs/LICENSING.md` rule 2). Version 3.0 works with our CrossOver source runtime; the user imports it from their own download (ADR 0014) |
| Sparkle | MIT | `LICENSE` on sparkle-project/Sparkle `2.x` | Yes, with notice |

## Swift package dependencies

| Package | Version | Licence | Purpose | Approved by |
|---|---|---|---|---|

## Build and development tools (not shipped)

| Tool | Version | Licence | Purpose |
|---|---|---|---|
| SwiftLint (via Homebrew `swiftlint`) | 0.65.1 | MIT (as reported by Homebrew) | Style and safety checks in `make lint` and CI |
| swift-format (bundled with Xcode) | 6.3.0 | Apache 2.0 | Formatting checks in `make lint` and CI |
| innoextract (via Homebrew `innoextract`) | 1.9 | zlib (as reported by Homebrew; pending review against https://constexpr.org/innoextract/) | Called by the app, when installed, to unpack Inno Setup installers instead of running them (Wine crashes on some, see `docs/GAME_TESTS.md`). Not bundled yet; bundling would need a notice |
| GNU Bison (via Homebrew `bison`) | 3.8.2 | GPL 3.0 or later, with an exception for generated parsers (pending review) | Generates Wine's parsers during the Wine build spike |
| Meson and Ninja (via `pip` or Homebrew) | Meson 1.11.2, Ninja 1.13.2 | Apache 2.0 (both, as reported by their projects) | Build GLib and GStreamer during the Wine build (`video.sh`); nothing from them is shipped |
| Vulkan headers (via Homebrew `vulkan-headers`) | 1.4.363.0 | Apache 2.0 (as reported by Homebrew) | Header files for compiling the `vulkan-clear` test program; nothing from them is shipped |
| MinGW w64 (via Homebrew `mingw-w64`) | 14.0.0 (Homebrew 14.0.0_3, GCC 16.2.0) | Mixed: ZPL 2.1, GPL 2.0 or later, GPL 3.0 or later, LGPL, GCC Runtime Library Exception 3.1 (as reported by Homebrew; pending review against https://www.mingw-w64.org/) | Cross compiles the Windows test programs in `TestFixtures/WindowsPrograms/`. Parts of its runtime and libgcc are linked into those test programs, which are not shipped |
