# Coding standards

How code is written in this repository. It applies to every contributor: humans, Claude Code and any other agent.

**Read this file in full before writing or changing any code.** If a rule here conflicts with `SECURITY.md`, `SECURITY.md` wins. If a rule seems wrong for a situation, stop and ask the maintainer rather than quietly breaking it.

---

## 1. Core principles

These come first. Every other rule in this file is an application of them.

1. **Correct before clever.** Code must do exactly what it claims, handle failure honestly and never pretend something worked.
2. **Simple before general.** Write the simplest code that meets today's requirement. Do not build for imagined future needs. No speculative options, parameters, protocols, generics, plugin systems or configuration.
3. **One source of truth.** Every piece of knowledge (a rule, a constant, a path layout, a format) lives in exactly one place. Everything else refers to it.
4. **Reuse before writing.** Before writing anything, search the repository for code that already does it or nearly does it. Use it, or extend it carefully. Never write a second version.
5. **Small and focused.** Each type, function and file has one job you can describe in one sentence without the word "and".
6. **Readable by a newcomer without comments.** Optimise for the next person reading the code, who may have no context. The code must explain itself through names, small functions and types. Code contains no comments (section 5.4).
7. **Leave it better, but stay in scope.** Fix what you touch properly. Do not refactor unrelated code in the same change; note it as a follow up instead.

---

## 2. Duplication and reuse

* **Search first.** Before adding a function, type, constant or script, search for existing ones (`grep`, symbol search). Mention in your plan what you found and reused.
* **Never copy and paste logic.** If you need the same behaviour twice, extract it into one well named function or type and call it from both places.
* **Shared code lives at the lowest sensible level.** Value types and errors used by several kits go in `CoreModels`. Helpers used by one kit stay private to that kit. Do not create a general `Utils` or `Helpers` dumping ground; name things by what they do.
* **Constants are defined once.** Paths, file names, timeouts, version numbers, environment variable names and limits are named constants in one place, never repeated literals.
* **Same shape is not same meaning.** Only merge code that changes for the same reason. Two pieces of code that look alike but represent different rules should stay separate; merging them creates a wrong abstraction that is harder to fix than duplication. If unsure, ask.
* **Documentation follows the same rule.** Do not restate another document; link to it.

---

## 3. Avoiding unnecessary complexity

Before adding any of the following, you must be able to point to a current requirement (PRD ID or roadmap item) that needs it:

* A new protocol (exception: protocols at module boundaries, see section 4).
* A generic type or function.
* A new module, package or target.
* A configuration option, flag or environment variable.
* A dependency (also needs maintainer approval, `THIRD_PARTY.md` entry and possibly an ADR).
* Caching, concurrency, retries or background work.
* An abstraction with a single implementation and no test double need.

Other rules:

* Prefer plain functions and value types (`struct`, `enum`) over classes. Use `actor` only for shared mutable state.
* Prefer standard library and Apple framework features over custom code.
* Keep functions short (aim for under about 40 lines) and shallow (no more than about three levels of nesting). Use early returns with `guard`.
* No dead code, commented out code, unused parameters or "might need it later" code. Git remembers.
* No TODO without a linked issue or roadmap item.

---

## 4. Architecture rules

`docs/ARCHITECTURE.md` is the source of truth for modules. In short:

* Dependencies point one way: app, then features, then kits, then `CoreModels`. Kits never import the app or features. `CoreModels` imports nothing of ours.
* Cross module calls go through protocols so tests can inject fakes. Inside a module, use concrete types.
* Game specific behaviour lives in profiles (data), never in Swift code and never in views.
* Views contain no business logic. View models call kits.
* Managers that own mutable state (`RuntimeManager`, `PrefixManager`, `LaunchSupervisor`) are actors.
* Types that must only be created after validation (for example `ValidatedProfile`) have non public initialisers so they cannot be built any other way. Use the type system to make invalid states impossible.

---

## 5. Swift

### 5.1 Language and safety

* Swift 6 with strict concurrency checking. Fix concurrency warnings; never silence them with `@unchecked Sendable` or `nonisolated(unsafe)` without an ADR or maintainer approval, with the reason it is safe recorded there.
* No force unwraps (`!`), `try!`, `as!` or `fatalError` outside tests. Handle the failure or model it in the type.
* Only view models and views are `@MainActor`. Never block the main thread.
* Prefer `let` over `var`, value types over reference types, `private` over wider access. Make things `public` only when another module needs them.
* File system paths are `URL`s, never raw strings. Resolve and validate them against their expected root before use.
* External processes use `Process` with an executable `URL` and an argument array. Never a shell, never string concatenation (`SECURITY.md`).

### 5.2 Errors

* Errors are typed enums conforming to `UserFacingError`: a plain English message for the UI and a technical detail string for diagnostics.
* Never swallow errors (`try?` that discards meaning, empty `catch`). Either handle, convert to a more meaningful error, or propagate.
* Fail early with a clear error rather than continuing in a bad state.

### 5.3 Naming

* Follow the [Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/).
* Names say what something is or does, in full words: `prefixDirectory`, not `pd` or `dir2`.
* Booleans read as assertions: `isRunning`, `hasValidChecksum`.
* No vague names: `Manager`, `Helper`, `Util`, `Data`, `Info` on their own say nothing. `RuntimeManager` is acceptable because the architecture defines it.

### 5.4 No comments in code

The maintainer reviews code without comments, so **code files contain no comments at all**: no doc comments, no inline comments, no file headers, no commented out code. This applies to every language in the repository (Swift, C, shell, configuration).

* If code needs a comment to be understood, rewrite it: better names, a smaller function, a named constant or a dedicated type.
* Explanations that must exist (why a design was chosen, a security reason, a workaround for an upstream bug, how to run a script) go in the folder's `README.md`, the relevant document in `docs/`, an ADR, or the commit message.
* The only allowed exceptions are lines a tool requires to work, such as a script's `#!/bin/bash` line or a C header's include guard. Nothing else.
* UK English everywhere: names, documentation and UI strings (colour, behaviour, licence as a noun).

### 5.5 Logging

* Use `os.Logger` with one subsystem per package, plus the `DiagnosticsKit` file sink.
* All log output passes through the `Redactor`. Never log credentials, tokens, full environment dumps or personal paths without redaction.

### 5.6 Formatting

Enforced by `.swift-format` and `.swiftlint.yml`. SwiftLint also has project rules that turn parts of this document into automatic checks: `no_comments` (section 5.4, except the `swift-tools-version` line every `Package.swift` needs), `no_unchecked_sendable` (section 5.1) and `no_shell_process` (`SECURITY.md`).

* `swift-format` and SwiftLint, configured in the repository. Code must pass `make lint` with no new warnings. Do not disable lint rules inline; if a rule is wrong for the project, change the configuration with the maintainer's approval.

---

## 6. Tests

Strategy and test types are defined in `docs/TESTING.md`. Coding rules:

* Write tests alongside or before the code. A change without tests needs a stated reason.
* Use Swift Testing (`@Test`, `#expect`) for new tests; XCTest only where needed.
* Test behaviour through public interfaces, not private details.
* One behaviour per test, named after it: `rejectsProfileWithPathTraversal`.
* Tests are deterministic: no real network, no sleeping for timing, no dependence on the machine's installed runtimes unless marked as an integration test.
* Shared test helpers and fixtures live in one place per package. Do not duplicate setup across tests; extract a helper.
* Security sensitive code (validation, redaction, path handling, process launching) needs tests with malicious inputs.

---

## 7. Shell scripts

Scripts live in `Scripts/` (or a spike folder) and follow `Scripts/README.md`. In addition:

* `#!/bin/bash` and `set -euo pipefail` unless there is a stated reason not to (for example a read only report that must continue past failures).
* Quote every variable: `"$var"`. Use arrays for argument lists.
* Never use `eval`, `sh -c`, backticks or unquoted command substitution.
* Never require `sudo`. Never change security settings. Never delete outside a directory the script created.
* Use absolute paths to system tools where it matters for safety (`/usr/bin/...`).
* Document what each script does, whether it changes anything and how to run it in `Scripts/README.md`, not in the script.
* Must pass `shellcheck` once it is part of `make lint`.
* If a script grows past roughly 150 lines or needs real data structures, it should probably be Swift instead. Ask.

---

## 8. C source (test fixtures only)

The Windows test programs in `TestFixtures/` are the only C in the repository.

* Smallest possible program that tests one capability. No shared framework between fixtures unless two fixtures genuinely need the same code.
* Compile with warnings on and treated as errors (`-Wall -Wextra -Werror`).
* Check every return value from Windows API calls and exit with a distinct non zero code on failure, so the spike can tell what broke.
* Exit on its own (fixed timeout) so automated runs never hang.
* Never commit compiled binaries.

---

## 9. Changes and commits

* One concern per change. A change that needs "and" in its description is probably two changes.
* Commit messages: `type: summary` (for example `feat:`, `fix:`, `docs:`, `test:`, `chore:`), with roadmap or requirement IDs where relevant.
* Update documentation, ADRs and `THIRD_PARTY.md` in the same change as the code they describe.

---

## 10. Self review checklist

Run through this before calling any change finished. Agents must state in their summary that they did.

* [ ] I searched for existing code and reused it; I added no duplicate logic, constants or documentation.
* [ ] Every new type, protocol, option and file is needed by a current requirement.
* [ ] Names are clear to someone with no context.
* [ ] No comments in code, and no force unwraps, `try!`, swallowed errors, dead code or stray TODOs.
* [ ] Module dependency directions are respected.
* [ ] Tests cover the new behaviour, including failure and malicious input where relevant.
* [ ] `make build`, `make test` and `make lint` pass (once they exist), and I listed exactly what I ran.
* [ ] The `SECURITY.md` section 2.8 checklist passes.
* [ ] Documentation is updated, and nothing is restated that lives elsewhere.
* [ ] I stated plainly what I could not verify.
