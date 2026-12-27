# Licensing

> This document is engineering guidance, not legal advice. Have licence decisions for distribution reviewed by someone qualified before release.

---

## 1. Why this matters early

The project's own licence depends on what we link, bundle and redistribute. Choosing the wrong licence or bundling something we may not redistribute can block release. Phase 0 includes a licence review for this reason.

## 2. Components to review

The table below lists what to check, not final conclusions. Verify each against the component's current licence text and record findings in `THIRD_PARTY.md`.

| Component | Commonly known licence | Key question for us |
|---|---|---|
| Wine | LGPL 2.1 or later | If we ship Wine builds, we must provide corresponding source and our modifications |
| CrossOver's published Wine source | LGPL (as published by CodeWeavers) | Same as Wine; check which parts are published and which are not |
| DXVK | zlib | Notice requirements; macOS support status |
| DXMT | MIT up to v0.80, LGPL 2.1 for later releases | Which version we use decides MIT notice only or LGPL source obligations |
| VKD3D Proton | LGPL 2.1 | Source obligations if shipped |
| MoltenVK | Apache 2.0 | Notice requirements |
| Apple Game Porting Toolkit / D3DMetal | Apple proprietary licence | Almost certainly not redistributable by us; can users install it separately and can we integrate with it on Apple's terms? |
| Sparkle (if adopted) | MIT | Notice |
| Other Swift packages | Varies | Record each one |

## 3. Rules

1. Never commit or ship a component until its licence is recorded and redistribution is confirmed.
2. Proprietary components are treated as **user installed, optional** unless a written licence permits redistribution.
3. Preserve all copyright and licence notices. Ship a combined notices file with the app.
4. If we distribute LGPL binaries, publish corresponding source (including our patches) for each released version.
5. Keep game files, Windows system files from Microsoft and copyrighted assets out of the repository entirely. Microsoft components a game needs (so far only the Visual C++ Redistributable) are downloaded by the user's app from Microsoft at the user's request, pinned by SHA 256, and never stored or forwarded by us (`THIRD_PARTY.md`).
6. Copy code from other projects only when licences are compatible, with attribution, and with an ADR.

## 4. Choosing the project licence

Candidates to consider once Phase 0 is complete:

* **Permissive (MIT or Apache 2.0):** maximum reuse; Apache 2.0 adds an explicit patent grant.
* **Weak copyleft (MPL 2.0 or LGPL):** keeps modifications to our files open while allowing wider use.
* **Strong copyleft (GPL 3.0):** keeps derivatives open; consider compatibility with any code we reuse.

Record the decision and reasoning in an ADR. Add a `LICENSE` file only after that ADR is accepted.

## 5. Trademarks

Do not use Steam, Windows, DirectX, Apple, Mac, CrossOver or other trademarks in the product name or logo. Refer to them descriptively only (for example "runs Windows games on Apple Silicon Macs").
