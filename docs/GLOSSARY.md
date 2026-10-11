# Glossary

| Term | Meaning |
|---|---|
| Wine | An open source compatibility layer that runs Windows programs on Unix like systems, including macOS, by implementing Windows APIs. It is not an emulator and not a sandbox. |
| Runtime | A specific, versioned build of a compatibility layer (plus its components) that the app manages. |
| Prefix | A directory containing a self contained Windows environment (drive_c, registry). Also called a bottle in some products. |
| WoW64 | Windows on Windows 64: the mechanism for running 32 bit Windows code on a 64 bit system. Wine's newer WoW64 mode matters on macOS, which has no 32 bit support. |
| Rosetta 2 | Apple's translation layer that runs x86_64 Mac code on Apple Silicon. Most Wine builds for macOS are x86_64 and need it. |
| Graphics translation | Converting DirectX calls made by a game into calls the Mac's GPU understands (Metal). |
| D3DMetal | Apple's DirectX to Metal translation component, distributed with the Game Porting Toolkit under Apple's terms. |
| Game Porting Toolkit (GPTK) | Apple's toolkit for evaluating Windows games on Mac, built on Wine and including D3DMetal. |
| DXVK | Translates Direct3D 8 to 11 into Vulkan. |
| VKD3D Proton | Translates Direct3D 12 into Vulkan. |
| MoltenVK | Implements Vulkan on top of Metal, allowing Vulkan based translators to run on macOS. |
| DLL override | A setting telling Wine whether to use its built in implementation of a DLL or a native Windows one. |
| Anti cheat | Software that detects cheating, often by inspecting the system at a low level; frequently incompatible with Wine. |
| DRM | Digital rights management: technical restrictions on copying or running software. We never circumvent it. |
| Profile | A versioned, declarative JSON description of how to run one game on a tested configuration. |
| Test record | A dated, immutable record of a compatibility test run following `docs/TESTING.md`. |
| ADR | Architecture Decision Record: a short document capturing a significant decision. |
| Phase gate | The exit criteria a roadmap phase must meet before the next begins. |
