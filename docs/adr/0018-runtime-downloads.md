# ADR 0018: Susi installs its Wine runtime from a pinned archive

* **Status:** Accepted. The maintainer chose this repository's releases as the host on 2026-12-28
* **Date:** 2026 10 17
* **Deciders:** maintainer (buricodes), who asked for the best route to let other people use Susi ("do what is the best") and plans to make the repository public later
* **Related requirements:** FR-RT-01, FR-RT-02, FR-SEC-01, ADR 0002, ADR 0005, `docs/LICENSING.md`, `SECURITY.md`

## Context

Susi only works on the maintainer's Mac: its Wine runtime was built there by hand, which takes about 30 minutes and developer tools. Players need a one click way to get a runtime. The memory of 2026-10-14 deferred runtime downloads until the repository goes public; downloads from a private repository need the owner's login, so they cannot serve other people.

## Options considered

1. **Download a packed runtime pinned by SHA 256** in the app, from a public host chosen later.
2. **Build the runtime on each Mac.** No hosting, but slow, loud and only for developers.
3. **Fetch a list of runtimes from the internet.** Flexible, but a compromised list could point at anything.

## Decision

Option 1, with the list of runtimes shipped inside the app.

* `Scripts/package-runtime.sh` packs a runtime folder into `<name>.tar.xz` (the CrossOver based runtime: 561 MB to 85 MB) and prints its entry.
* `Runtimes/runtimes.json`, copied into the app, lists each runtime with its SHA 256 and, once hosted, an HTTPS address on `github.com`. An entry without an address can only be installed from a file.
* Susi downloads with the same verified downloader as Microsoft's components, checks the fingerprint, unpacks with the system's `tar` into a staging folder inside its own `Runtimes` folder, and moves the runtime into place only if it is exactly `<name>/bin/wine`. Nothing outside Susi's folder changes, and nothing is stripped of quarantine.
* The Runtimes screen offers Download or Install from File…; the Library shows a banner while no runtime works.

## Consequences

* Before any runtime is published: the repository (or a separate public one) must host it, the corresponding source of Wine (CodeWeavers' CrossOver source) and our patches must be published beside it, and the bundled libraries (FreeType, GMP, GnuTLS and the others in `lib/`), MoltenVK (Apache 2.0) and DXMT 0.80 (MIT) need entries in `THIRD_PARTY.md` (`docs/LICENSING.md` rule 4). These are "stop and ask" items for the maintainer.
* Downloaded files have no quarantine attribute because Susi downloads them itself, so Gatekeeper does not prompt for each library. If that changes in a future macOS, the runtime will need signing.
* A new runtime build means a new SHA 256 in `runtimes.json` and a new app build; old apps keep installing the runtime they know.
* Tested on 2026-10-17: a fresh support folder installed the packed runtime from a file, chose it, and ran the Direct3D 11 triangle (`RealRuntimeInstallTests`).
