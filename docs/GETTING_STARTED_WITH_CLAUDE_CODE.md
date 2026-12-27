# Getting Started with Claude Code

A practical, step by step guide to start building this product with Claude Code, including ready to use prompts for the first tasks.

---

## 1. One time setup

1. Create an empty Git repository and copy this documentation set into it.
2. Commit: `docs: initial product and engineering documentation`.
3. Install Claude Code and open it in the repository root.
4. Confirm Claude Code has picked up `CLAUDE.md` by asking: "Summarise the golden rules and current phase from CLAUDE.md."

## 2. How to run each session

* Begin with: "Read CLAUDE.md, then the documents relevant to this task."
* Use plan mode for anything larger than a small fix, and edit the plan before approving.
* One roadmap item per session or pull request.
* End each session by asking for a summary of what changed, what was run and what still needs testing on your Mac.
* Run the result yourself, review the diff, then commit.

## 3. Phase 0 prompts (in order)

### Prompt 1: Repository skeleton (P0.2)

```
Read CLAUDE.md and docs/ARCHITECTURE.md. Create the empty directory skeleton from
the "Target repository layout" in CLAUDE.md, with a short README.md in each top
level folder explaining its purpose. Do not create Swift packages yet. Plan first.
```

### Prompt 2: Environment check script (P0.1)

```
Read docs/APPROACH.md section 3. Write Scripts/check-environment.sh that prints:
Mac model, chip, macOS version and build, Xcode version, whether Rosetta 2 is
installed, available disk space. Use only built in macOS tools. It must not
require sudo or change anything. Then create docs/FEASIBILITY.md with a section
where I will paste the output.
```

### Prompt 3: Fixture executables (P0.3)

```
Read docs/TESTING.md section 1.3. Create TestFixtures/ with source code for three
tiny Windows programs: a console hello world, a GUI window that shows a message,
and a Direct3D 11 program that draws a triangle and exits after 10 seconds. Add a
build script that cross compiles them on macOS with MinGW w64 (installable via
Homebrew), and document the toolchain and licence in TestFixtures/README.md.
Do not commit any compiled binaries.
```

### Prompt 4: Runtime spike scaffold (P0.4)

```
Read docs/APPROACH.md sections 3.2 and 3.4. Create Spikes/runtime-evaluation/
with a README template recording versions and results per runtime route, and a
script that, given a path to a Wine binary, creates a fresh prefix in a temporary
directory, runs each fixture with a timeout, captures stdout, stderr and exit
codes to an output folder, and prints a summary table. Use argument arrays only,
never eval or sh -c. I will obtain and install runtimes myself.
```

You then run the spike on your Mac with each candidate runtime and paste results into `docs/FEASIBILITY.md`.

### Prompt 5: Licence inventory (P0.7)

```
Read docs/LICENSING.md and THIRD_PARTY.md. For each component listed in
LICENSING.md section 2, add a row to THIRD_PARTY.md marked "pending review" with
the licence name you believe applies and the official source location to check.
Clearly mark anything you are unsure about. Do not state conclusions as facts.
```

Then verify each licence yourself against the official sources.

### Prompt 6: Draft ADRs (P0.8)

```
Read docs/FEASIBILITY.md and docs/adr/README.md. Draft ADRs 0005 to 0008 for
the first runtime route, minimum macOS version, project licence options and the
first graphics path, using docs/adr/0000-template.md. Set status to Proposed and
base every claim on FEASIBILITY.md; list open questions where evidence is missing.
```

You review, edit and accept the ADRs. Update "Current phase" in `CLAUDE.md` to Phase 1 when the gate passes.

## 4. Phase 1 prompt pattern

For each roadmap item P1.1 to P1.11:

```
Implement roadmap item P1.<n> (<requirement IDs>). Read CLAUDE.md, SECURITY.md
and the relevant sections of docs/ARCHITECTURE.md first. Plan first and wait for
approval. Write tests alongside the code. Run make build, make test and make lint.
Finish with a summary listing commands run and anything not verified.
```

Suggested order: P1.1, P1.2, P1.3, P1.4, P1.5, P1.6, P1.7, P1.8, P1.9, P1.10, P1.11. The early kits (diagnostics, persistence, profiles) have no hardware dependency, so Claude Code can build and test them fully.

## 5. Useful habits

* Keep `CLAUDE.md` accurate. When commands, phase or conventions change, update it straight away.
* When Claude Code makes the same mistake twice, add a rule to `CLAUDE.md`.
* Ask Claude Code to review its own diff against `SECURITY.md` section 2.8 before you review it.
* Use `/clear` between unrelated tasks to keep context focused.
