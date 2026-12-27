# ADR 0026: Video playback in the Wine runtime with GStreamer

* **Status:** Accepted, to be reviewed
* **Date:** 2026 11 22
* **Deciders:** maintainer (buricodes), who asked for whatever makes games run ("as long as it works i'm fine with that")
* **Related requirements:** FR-RT-01, ADR 0014, ADR 0018, ADR 0021

## Context

Games play intro videos and cutscenes through Media Foundation or DirectShow. In Wine, both hand the actual decoding to `winegstreamer`, which needs GStreamer on the Mac side. Susi's runtimes were built `--without-gstreamer`, so `winegstreamer` was missing: the `video-decode` fixture could not open an H.264 MP4 (exit code 26), and games that need their videos can show black screens, skip them or stop.

## Options considered

1. **Leave video out.** Games with videos stay broken or unpredictable.
2. **Use Homebrew's GStreamer.** Users would need Homebrew, and its build is arm64, while Wine runs as Intel code under Rosetta.
3. **Build GLib and GStreamer from the source archive the runtime's Wine already comes from, with only the plugins games need, and ship them inside the runtime.**

## Decision

Option 3, in `Spikes/wine-build/video.sh`, used by `build-wine.sh … crossover`:

* GLib and GStreamer are built for Intel with Meson and Ninja from `sources/glib` and `sources/gstreamer` of the pinned archive. GLib's own small dependencies (PCRE2, libffi, proxy-libintl, gvdb) come from the versions pinned in its `subprojects` files.
* Only these plugins are built: `coreelements`, `app`, `audioconvert`, `audioresample`, `playback`, `typefind`, `videoconvertscale`, `opengl`, `audioparsers`, `avi`, `deinterlace`, `id3demux`, `isomp4`, `videofilter`, `wavparse`, `applemedia`, `videoparsersbad` and `asf`. There is no FFmpeg and no GPL code. H.264 video and AAC audio are decoded by macOS's own VideoToolbox and AudioToolbox through `applemedia`, so Susi ships no patented decoders.
* Libraries sit beside Wine's in `lib/`, plugins in `lib/gstreamer-1.0`, all relocated to `@rpath` like the other dependencies. Licences go to `share/susi/licenses`.
* `WineRuntime` sees `lib/gstreamer-1.0` and gives every launch `GST_PLUGIN_SYSTEM_PATH` (only the runtime's plugins, never ones installed elsewhere on the Mac), `GST_REGISTRY` (a plugin cache file inside the prefix) and `GST_REGISTRY_FORK=no` (GStreamer reads its plugins in the same process instead of forking inside a Wine process).

## Consequences

* On the test runtime built this way, `video-decode` decodes 10 frames from a 64-bit and a 32-bit program. Without `videofilter` (which provides `videoflip`) Wine's pipeline does not link and the file fails to open, so that plugin is required.
* The runtime grows by about 15 MB.
* Shipping the runtime means publishing GLib's and GStreamer's source with it (LGPL), which the pinned archive and `SOURCES.txt` already cover.
* Formats without a macOS decoder (for example WMV and Bink inside Windows Media containers) still do not play. Add plugins only when a game needs them.
* Building now needs Meson and Ninja (`THIRD_PARTY.md`, build tools).
