# Third Party Components

Every third party component that the project depends on, builds, downloads or integrates with must appear here before it is merged. Keep this file accurate; it feeds the notices shipped with the app.

| Component | Version or commit | Licence | How used (linked, bundled, downloaded at runtime, user installed) | Redistribution confirmed | Notice required | Source link | Added in |
|---|---|---|---|---|---|---|---|
| _example: Wine_ | _x.y_ | _LGPL 2.1 or later_ | _downloaded at runtime_ | _pending review_ | _yes_ | _url_ | _PR #_ |
| Wine (spike only) | 11.0, plus patch `Spikes/wine-build/patches/0001-*` | LGPL 2.1 or later | Built from source in `Spikes/wine-build/`, not shipped | pending review | yes, if ever shipped (source and patches must be published) | https://dl.winehq.org/wine/source/11.0/ | P0.4 |
| FreeType (spike only) | 2.14.3 | FreeType Licence or GPL 2.0, at the user's choice (pending review) | Built from source for the Wine build, not shipped | pending review | yes, if ever shipped | https://freetype.org/ | P0.4 |
| DXMT (spike only) | v0.80 | MIT (v0.80 is the last MIT release; later releases are LGPL 2.1) | Downloaded release copied into test Wine builds, not shipped | pending review | yes, if ever shipped | https://github.com/3Shain/dxmt | P0.4 |

## Swift package dependencies

| Package | Version | Licence | Purpose | Approved by |
|---|---|---|---|---|

## Build and development tools (not shipped)

| Tool | Version | Licence | Purpose |
|---|---|---|---|
| GNU Bison (via Homebrew `bison`) | 3.8.2 | GPL 3.0 or later, with an exception for generated parsers (pending review) | Generates Wine's parsers during the Wine build spike |
| MinGW w64 (via Homebrew `mingw-w64`) | 14.0.0 (Homebrew 14.0.0_3, GCC 16.2.0) | Mixed: ZPL 2.1, GPL 2.0 or later, GPL 3.0 or later, LGPL, GCC Runtime Library Exception 3.1 (as reported by Homebrew; pending review against https://www.mingw-w64.org/) | Cross compiles the Windows test programs in `TestFixtures/WindowsPrograms/`. Parts of its runtime and libgcc are linked into those test programs, which are not shipped |
