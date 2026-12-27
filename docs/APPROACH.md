# Engineering Approach

How we build this product: the principles, the order of work, how decisions are made, and how we use Claude Code safely and productively.

---

## 1. Principles

1. **Runtime first, UI second.** A beautiful launcher for a runtime that does not work is worthless. Prove the runtime on real hardware before building features around it.
2. **Manage, do not reinvent.** We integrate Wine and graphics translation layers. We do not fork them unless there is a documented technical reason.
3. **Evidence over optimism.** Every compatibility claim, performance claim and support statement is backed by a reproducible record.
4. **Small, tested, reversible steps.** Small pull requests, one concern each, with tests. Any risky change can be rolled back.
5. **Declarative over imperative.** Game specific behaviour is data (profiles), not code paths.
6. **Secure by default.** `SECURITY.md` is a requirement, not a suggestion.
7. **Upstream citizenship.** Fix bugs upstream where we can; credit upstream generously.
8. **Honest scope.** A narrow product that works beats a broad product that sometimes works.

---

## 2. Phase gated delivery

Work is organised into phases (see `ROADMAP.md`). Each phase has a **gate**: explicit exit criteria that must be met before the next phase begins. If a gate fails, we revise the plan, not lower the bar.

```
Phase 0 Feasibility  ->  gate: runtime proven on hardware, licences understood
Phase 1 Core app     ->  gate: app launches a test executable end to end
Phase 2 Gaming MVP   ->  gate: 3 to 5 games with reproducible results
Phase 3 Steam        ->  gate: Steam acceptance criteria met
Phase 4 Alpha        ->  gate: external testers succeed unaided
Phase 5 RC           ->  gate: security and licence reviews passed
```

---

## 3. Phase 0 in detail: spike, measure, decide

Phase 0 answers questions; it does not build product.

### 3.1 Questions to answer

1. Which runtime options run on current Apple Silicon and macOS, and how are they built or obtained?
2. Does a simple Windows console program run? A simple GUI program? A DirectX 11 sample? A DirectX 12 sample?
3. What does each option require: Rosetta 2, specific macOS versions, specific Xcode versions?
4. What are the licence and redistribution terms for each component?
5. Can the Windows Steam client start and reach its login screen in the chosen runtime?
6. What exists already in the open source ecosystem, what is its licence and maintenance status, and what can we learn from it?

### 3.2 Candidate runtime routes to evaluate

| Route | Notes to verify |
|---|---|
| Upstream Wine (macOS build) | Licence LGPL 2.1 or later; check current macOS support, WoW64 mode and graphics paths |
| Wine built from CodeWeavers' published CrossOver sources | Source is published under LGPL; check build effort and patches relevant to macOS gaming |
| Apple Game Porting Toolkit / D3DMetal | Check current licence terms carefully; likely cannot be redistributed by us; may be usable as a user installed component |
| DXVK with MoltenVK | Check macOS support status and feature limitations of Vulkan over Metal |
| DXMT (Direct3D 10 and 11 to Metal) | Added 2026-10-12 after the prior art survey (`docs/FEASIBILITY.md` section 5). MIT up to v0.80, LGPL 2.1 after; check which Wine builds it works with |

### 3.3 Prior art to study (check current status and licences first)

Existing open source macOS launchers and wrappers for Wine (for example Whisky, Kegworks or Sikarugir, Heroic Games Launcher) and community maintained Wine builds for macOS. Study their approach, problems and decisions. Copy code only if the licence is compatible and the decision is recorded in an ADR.

### 3.4 Spike rules

* Spikes live in `Spikes/` and are throwaway. They do not need tests, but they need a README describing what was tried and what happened.
* Record exact versions of everything: macOS build, Mac model, runtime version and commit, Rosetta status, test binary hash.
* A reproducible failure is a valid and valuable result.

### 3.5 Phase 0 output

A feasibility report (`docs/FEASIBILITY.md`) plus ADRs for: first runtime, minimum macOS version, licence of the project, graphics path for the first gaming milestone.

---

## 4. Decision making

* **ADRs** (`docs/adr/`) record significant decisions: context, options, decision, consequences. Use `0000-template.md`.
* A decision is significant if it affects architecture, security, licensing, dependencies, the profile schema or user facing scope.
* ADR statuses: Proposed, Accepted, Superseded, Rejected.
* Claude Code may draft ADRs. Only the maintainer accepts them.

---

## 5. Working with Claude Code

### 5.1 Session pattern

1. Start by asking Claude Code to read `CLAUDE.md` and the documents relevant to the task.
2. Use plan mode for anything non trivial. Review and edit the plan before implementation.
3. Give one task at a time, scoped to a roadmap item and requirement IDs.
4. Ask for tests first or alongside.
5. Require a final summary that lists commands run and anything not verified.
6. Review the diff yourself. Run it on your Mac. Then commit.

### 5.2 Good task prompts

Reference requirements and constraints explicitly:

> Implement FR-RT-02 (runtime detection) in `RuntimeKit`. Read `docs/ARCHITECTURE.md` section 4.2 first. Define a `RuntimeDetector` protocol and a `WineRuntimeDetector` implementation that checks for a runtime at a configurable path and for Rosetta 2. Add unit tests using a fake file system. Plan first and wait for my approval.

### 5.3 Things to keep for the human

* Accepting ADRs and choosing licences.
* Approving dependencies and entitlements.
* Running anything on real hardware and recording compatibility results.
* Merging to `main` and signing releases.
* Anything involving Steam accounts.

### 5.4 Guarding against AI specific failure modes

| Failure mode | Guard |
|---|---|
| Invented APIs or flags | Require references to documentation; build and test before merging |
| Overconfident claims of testing | `CLAUDE.md` honesty rule; reviewer checks the summary |
| Large sprawling changes | One concern per PR; reject and split |
| Silent scope creep | Tasks tied to roadmap items and requirement IDs |
| Security shortcuts | Security checklist in PR template |

---

## 6. Definition of Done

A change is done when:

* It traces to a requirement ID or roadmap item.
* It builds with no new warnings under strict concurrency.
* Tests cover the new behaviour and pass.
* Lint and format checks pass.
* Security checklist items are satisfied.
* Documentation, ADRs and `THIRD_PARTY.md` are updated where relevant.
* UI strings are in the string catalogue and accessible (labels for VoiceOver).
* The maintainer has reviewed and, where hardware matters, run it.

---

## 7. Branching and commits

* Trunk based: short lived feature branches off `main`, merged through pull requests.
* Conventional Commits style messages, with requirement IDs: `feat(runtime): detect Rosetta 2 [FR-RT-02]`.
* `main` must always build and pass tests.
* Tag releases with semantic versions once releases begin.
