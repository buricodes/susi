# Feasibility report (Phase 0)

The output of Phase 0. It answers the questions in `docs/APPROACH.md` section 3.1 with recorded evidence, and feeds the ADRs for the first runtime, minimum macOS version, project licence and first graphics path.

Every claim here must be reproducible. Record exact versions. A reproducible failure is a valid result.

Status: in progress.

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

To do. Record the toolchain version and the SHA 256 hash of each built fixture.

| Fixture | Source | Toolchain | SHA 256 |
|---|---|---|---|
| Console hello | | | |
| GUI window | | | |
| Direct3D 11 triangle | | | |

---

## 3. Runtime routes (P0.4)

To do. One block per route from `docs/APPROACH.md` section 3.2. Raw output lives in `Spikes/runtime-evaluation/`.

| Route | Version or commit | How obtained | Console | GUI | D3D11 | Notes |
|---|---|---|---|---|---|---|
| Upstream Wine (macOS build) | | | | | | |
| Wine from CrossOver sources | | | | | | |
| Game Porting Toolkit / D3DMetal | | | | | | |
| DXVK with MoltenVK | | | | | | |

---

## 4. Steam client (P0.5)

To do. Does the Windows Steam client start and reach its login screen? Do not log in during automated runs.

---

## 5. Prior art (P0.6)

To do. For each project: status, licence, approach, lessons.

---

## 6. Licences (P0.7)

To do. Summary only; the inventory lives in `THIRD_PARTY.md`.

---

## 7. Conclusions and proposed ADRs (P0.8)

To do once sections 1 to 6 have evidence.
