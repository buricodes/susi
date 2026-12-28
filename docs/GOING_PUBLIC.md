# Going public: checklist

What has to be true before the repository goes public and before a runtime download is published. Making the repository public, publishing a release and signing are the maintainer's decisions (`CLAUDE.md`).

## Repository

| Item | State |
|---|---|
| History free of private data | The public repository starts from one commit; the earlier history stays in a private archive (maintainer's decision, 2026-12-28). Scanned with gitleaks: only an invented token in `RedactorTests`. |
| Commit identity | Commits use GitHub's noreply address. |
| Proprietary files | None committed: no Windows games, Microsoft files or Apple D3DMetal (golden rule 4). |
| README and compatibility list | Up to date (`docs/COMPATIBILITY.md`, generated). |

## Runtime download (ADR 0018)

| Item | State |
|---|---|
| Licence texts inside the runtime | `wine-cx26.3-r6` has them in `share/susi/licenses`, with SOURCES.txt: Wine and its bundled libraries, MoltenVK and its dependencies, and the libraries built beside it. `build-wine.sh` copies them. |
| DXMT v0.80 notice | Included, with LLVM's, DXBCParser's and NVAPI's (`Spikes/wine-build/notices/`, copied by `install-dxmt.sh`). |
| Corresponding source | `Scripts/package-sources.sh` packs every source archive, the patches and the build scripts; published in the same release as the runtime. |
| Hosting | Releases of this repository (`Runtimes/runtimes.json`). |
| Signing and notarisation | Not yet: releases are signed ad hoc, so users approve it once in System Settings. Needs an Apple Developer account. |
