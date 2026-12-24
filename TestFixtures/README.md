# Test fixtures

Small, licence safe test material that we write ourselves: Windows test programs now, and later sample profiles (valid and deliberately malicious) and synthetic logs. See `docs/TESTING.md` section 1.3.

Never commit compiled binaries or anything we did not write ourselves.

## Windows test programs (roadmap item P0.3)

Nine tiny 64 bit Windows programs, linked against the Universal C Runtime (UCRT), each testing one capability of a compatibility runtime. Each exits on its own and reports what happened through its exit code.

| Program | Tests | Success means |
|---|---|---|
| `console-hello` | Starting a console program; passing output and exit code back | Prints `FIXTURE console-hello OK` and exits with 0 |
| `gui-window` | Opening a window and drawing text with Win32 and GDI | Window shows "Hello from a Windows GUI program" for 10 seconds, then exits with 0 |
| `d3d11-triangle` | Hardware Direct3D 11: device, run time shader compilation, presenting frames | Window shows a red, green and blue triangle for 10 seconds, then exits with 0 |
| `d3d12-clear` | Direct3D 12, used by many recent games: device, command queue, flip model swap chain, command lists, fences, presenting frames | Window fills with a colour that slowly shifts between red and blue for 10 seconds, then prints `FIXTURE d3d12-clear OK, adapter: <name>, frames: N` and exits with 0 |
| `dlss-check` | Whether a program may load the DLSS libraries (ADR 0030) | Prints `loaded` or `missing` for `d3d12`, `nvapi64` and `nvngx` and exits with 0 |
| `vulkan-clear` | Vulkan, the graphics interface RDR 2 and other recent games use: loading `vulkan-1.dll`, a hardware device, a window surface, a swap chain and presenting frames | Window fills with a colour that slowly shifts between blue and red for 10 seconds, then prints `FIXTURE vulkan-clear OK, device: <graphics chip>, frames: N` and exits with 0 |
| `audio-tone` | Sound output through Windows audio (`waveOut`, which Wine runs on the same Core Audio driver as WASAPI and XAudio2) (P2.8) | Plays a 440 Hz tone for 1.5 seconds, prints `FIXTURE audio-tone OK` and exits with 0 |
| `controller-input` | Game controllers through XInput (P2.8) | Listens for 10 seconds, prints each controller that connects and each button press, then `FIXTURE controller-input OK, controllers seen: N` and exits with 0. Passing with N = 0 only proves XInput works; plug in a controller and press buttons to test input |
| `window-modes` | Window behaviour games rely on (P2.8) | Switches to borderless full screen covering the monitor and back, minimises and restores, lists display modes and tests the current one with `CDS_TEST` (nothing is actually changed), prints `FIXTURE window-modes OK` and exits with 0 |
| `video-decode` | Video playback through Media Foundation, which games use for intro videos and cutscenes: opening an H.264 MP4 file with a source reader and decoding frames | Run as `video-decode.exe C:\test-video.mp4`; decodes 10 frames, prints `FIXTURE video-decode OK 10 frames` and exits with 0 |
| `fixture-installer` | Behaving like a game installer (roadmap item P1.10) | Copies `console-hello.exe` from its own folder to `C:\Program Files\Fixture Game\fixture-game.exe`, prints `FIXTURE installer OK` and exits with 0 |

A zero exit code is necessary but not sufficient. When testing by hand, also confirm with your own eyes that the window shows what the table says (`docs/TESTING.md`).

### Exit codes

Defined once in `WindowsPrograms/common/fixture.h`. Keep this table in step with it.

| Code | Meaning |
|---|---|
| 0 | Success |
| 1 to 9 | Not used by the fixtures. Windows and the C runtime use these: 1 is a common crash or failure code and 3 is what `abort()` returns, which is how DXMT and Wine components report fatal errors |
| 10 | Could not write to standard output |
| 11 | Could not create the window |
| 12 | Window opened but the text was never drawn |
| 13 | Could not create a hardware Direct3D 11 or Direct3D 12 device |
| 14 | Shader compilation or shader object creation failed (details on standard error) |
| 15 | Could not create a graphics resource (render target, vertex buffer, swap chain, command list or fence) |
| 16 | Presenting a frame failed, or no frame was presented |
| 17 | The installer could not find `console-hello.exe` beside itself, create the install folder or copy the program |
| 18 | No audio output device |
| 19 | Opening the audio device or playing the tone failed, or playback did not finish in time |
| 20 | XInput returned an error other than "not connected" |
| 21 | The window did not end up covering the monitor in borderless full screen |
| 22 | The window did not return to its windowed size and position |
| 23 | No display modes, or the current mode was rejected by `CDS_TEST` |
| 24 | Minimise or restore did not take effect |
| 25 | Vulkan is not available: no `vulkan-1.dll`, no instance with window surfaces, no graphics device that can show pictures in the window, or no device |
| 26 | No video file given, Media Foundation did not start, the file could not be opened or set to decode, or fewer than 10 frames were decoded |

Runs recorded before 2026-10-12 20:40 used codes 2 to 8 for the same meanings (for example 5 for no Direct3D 11 device).

### Layout

```
WindowsPrograms/
├── common/          # Exit codes, run duration and window helpers shared by the fixtures
├── console-hello/
├── gui-window/
├── d3d11-triangle/
├── fixture-installer/
├── audio-tone/
├── controller-input/
├── window-modes/
├── d3d12-clear/
├── dlss-check/
├── vulkan-clear/
├── video-decode/
└── build/           # Build output, ignored by Git
```

### Building

Toolchain: [MinGW w64](https://www.mingw-w64.org/), a cross compiler that builds Windows programs on macOS, plus the Khronos Vulkan headers for `vulkan-clear` (MinGW w64 has none). Install them with Homebrew, then build:

```bash
brew install mingw-w64 vulkan-headers
Scripts/build-fixtures.sh
```

`vulkan-clear` loads `vulkan-1.dll` at run time instead of linking to it, because MinGW w64 has no import library for it.

The script also writes `build/test-video.mp4` for `video-decode` with `Scripts/make-test-video.swift`: two seconds of generated colour gradients, 320 by 240, H.264, made with macOS's own encoder, so it carries no third party content.

The script prints the toolchain version and a SHA 256 hash for each program. Record both in `docs/FEASIBILITY.md` section 2. Builds are reproducible, so the same source and toolchain version give the same hashes.

### Licences

* **Fixture source code:** written for this project and covered by the project licence once it is chosen (`docs/LICENSING.md` section 4).
* **MinGW w64 toolchain:** used to build only, not shipped. The built programs contain small parts of the MinGW w64 runtime and of libgcc, which their licences intend to permit (GCC Runtime Library Exception). Recorded in `THIRD_PARTY.md` as pending review; confirm before distributing any built fixture.
* **Vulkan headers:** Apache 2.0, used to compile `vulkan-clear` only.
* The programs call Windows APIs such as Direct3D 11, Vulkan and the D3D compiler, which the compatibility runtime provides. No Microsoft files are used or committed.
