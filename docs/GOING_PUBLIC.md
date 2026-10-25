# Going public: checklist

What has to be true before the repository goes public and before a runtime download is published. Making the repository public, publishing a release and signing are the maintainer's decisions (`CLAUDE.md`).

## Repository

| Item | State |
|---|---|
| History free of private data | Checked 2026-10-18 over every commit: no personal Mac paths, work email, private game names, passwords, keys or tokens. Steam numbers appear only as an invented example in `RedactorTests` (written before Steam was set up) and passwords only as `hunter2` in the same tests. |
| Commit identity | Every commit is `buricodes <a personal address>`; that address becomes public with the history. Decide: keep it, or rewrite to a GitHub noreply address before going public. |
| Proprietary files | None committed: no Windows games, Microsoft files or Apple D3DMetal (golden rule 4). |
| README and compatibility list | Up to date (`docs/COMPATIBILITY.md`, generated). |

## Runtime download (ADR 0018)

| Item | State |
|---|---|
| Licence texts inside the runtime | `build-wine.sh` copies Wine, FreeType, GnuTLS, Nettle, GMP (with the GPL 3 text LGPL 3 builds on) and MoltenVK notices to `share/susi/licenses` since 2026-10-25; `wine-cx26.3-r2` has them, with SOURCES.txt naming every source. Bundled MoltenVK dependencies (SPIRV-Cross, glslang) still need their notices checked. |
| DXMT v0.80 notice | Missing: its release archive has no licence file, and MIT needs the copyright notice shipped. Add DXMT's `LICENSE` from tag v0.80. |
| Corresponding source | `share/susi/licenses/SOURCES.txt` names every source archive with its SHA and the patches. The CrossOver source archive and the patches must also be published beside each release (a copy, not only a link). |
| Hosting | Not chosen; a release of the public repository is the plan. |
| Signing and notarisation | Needs an Apple Developer account (maintainer's decision). |
