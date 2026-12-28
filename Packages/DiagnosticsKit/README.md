# DiagnosticsKit

Logging, redaction, per launch log files, log based problem detection and diagnostics export (roadmap items P1.3 and P2.7; FR-LCH-04, FR-DIAG-01, FR-DIAG-02, FR-DIAG-04; `SECURITY.md` threat T6). Depends only on `CoreModels`.

Every log line the app writes passes through a `Redacting` value first (`CLAUDE.md` golden rule 8).

## Types

| Type | Purpose |
|---|---|
| `Redacting` | Protocol with one method, `redact(_:)`. Other modules depend on this, so tests can use simple fakes |
| `Redactor` | The real redactor, built from the user's home directory, user name and environment |
| `RedactedLogger` | Writes to the macOS unified log (`os.Logger`) after redacting. Marks the already redacted text as public so it is readable in Console |
| `LaunchLogDirectory` | Creates `<root>/<game id>/<UTC timestamp>/` for one launch, with `stdout.log` and `stderr.log` paths |
| `RedactedLogWriter` | Actor that writes process output to a file, redacting complete lines, with a size limit (64 MB by default) |
| `LogClassifier`, `LogFinding` | Reads a launch's error log and reports known problems, each with a category, a plain English summary and a suggestion |
| `DiagnosticsBundle` | Writes a zip of a game's latest launch logs and a report, redacted again on the way out |
| `FolderArchive` | Zips a folder with the system's own archiver (`NSFileCoordinator` with `.forUploading`); also used by Share Setup |
| `String(logData:)` | Turns log bytes into text: UTF-8, or Latin 1 when the bytes are not valid UTF-8, so nothing is lost |
| `DiagnosticsError` | Errors with plain English messages, conforming to `UserFacingError` |

## What `Redactor` removes

Applied in this order, so the most specific secrets go first:

1. Values of sensitive environment variables (names containing password, token, secret, API key, session ID, cookie or login secure), when at least 4 characters long. Shorter values would cause false matches all over the log.
2. `Authorization` header values.
3. Values of sensitive keys in `key=value`, `key: value`, JSON and query string form, quoted or bare. Covers Steam's `steamLoginSecure` cookie.
4. Tokens in JSON Web Token form (`eyJ…`), which is how Steam's access and refresh tokens look.
5. Steam IDs (17 digits starting `7656119`).
6. Email addresses.
7. The home directory path, replaced with `~`. Only a whole path match counts, so `/Users/testuser2` is left alone when the user is `testuser`.
8. The user name as a whole word, ignoring case. This catches Wine's Windows style paths such as `C:\users\testuser`.

Patterns that fail to compile make `Redactor.init` throw rather than silently dropping a rule; a test constructs a `Redactor`, so a broken built in pattern fails the tests.

## Design notes

* **Line by line writing.** Process output arrives in chunks of any size, so a token can be split across two chunks. `RedactedLogWriter` buffers until a newline and redacts every complete line in the chunk in one pass; the last unfinished line is written by `finish()`. A secret never spans lines, so redacting a block of whole lines catches everything redacting them one by one would.
* **Size limit.** A broken game can print the same error hundreds of thousands of times a minute (seen with a Chromium based program on wined3d). Each log stops at 64 MB with a final line saying so, and the launcher (LaunchKit) buffers at most 256 chunks of output in memory. Before this, Susi kept every unwritten chunk and grew to over 100 GB.
* **Fast patterns.** The rules for sensitive names and email addresses only start matching at the beginning of a word. Without that, the regular expression engine retried from every letter, and redaction managed only about 1 MB a second.
* **Non UTF-8 output.** Windows programs can print bytes that are not valid UTF-8. Such lines are read as ISO Latin 1, which accepts every byte, so nothing is lost or crashes.
* **Safe folder names.** A game ID becomes a folder name, so `LaunchLogDirectory` only accepts it through `CoreModels.SafePathComponent`, which rejects empty names, `.`, `..`, slashes, backslashes, colons and control characters. That keeps every log inside the chosen root (`SECURITY.md` section 2.8).
* **No overwriting.** Each launch gets a new folder named to the millisecond; if it already exists, creation fails instead of mixing two launches' logs.

## Tests

Synthetic data only, never real tokens (`SECURITY.md` section 2.9). The pretend user is `testuser`.

## Problem detection (`LogClassifier`)

Signatures are plain text markers found in our own launches, not game names (`CLAUDE.md` golden rule 9). Each one maps to a `FailureCategory` (FR-DIAG-02):

| Marker in the error log | Category | Seen with |
|---|---|---|
| `wine: Unhandled` | Crash | Superposition's launcher on DXMT |
| `cross-process swapchain not supported`, `of other process: not implemented` | Settings problem (suggests `--in-process-gpu`) | Chromium based programs, whose window stays empty |
| `virtual_setup_exception stack overflow` or `nested exception` | Known incompatibility (suggests a 64 bit version) | 32 bit Inno Setup installer, 32 bit Unity game |
| `Unknown interface query 9d8e1289-…` (`IDXGIKeyedMutex`) | Settings problem (suggests Wine's own graphics for that program) | Superposition's launcher |
| `err:module:import_dll Library X.dll (which is needed by …)` | Missing Windows component, one finding per DLL, at most five; skipped when only a file in `C:\windows\` needs it (Wine's own files asking for parts a runtime build leaves out, such as `winegstreamer.dll` for `ir50_32.dll`) | Games missing a Microsoft runtime |

Every marker is a literal string, so a 64 MB log is scanned quickly; only lines containing `import_dll` go through a regular expression. Run against every launch log on the maintainer's Mac on 2026-10-14, it flagged exactly the launches that had failed and nothing in the ones that worked. `problemLines` picks the lines a problem report quotes: the newest 25 different lines with `err:` or `wine: ` in the last 1 MB of the log, each cut to 200 characters.

The app shows findings for the last launch even when the game exited normally, because a blank window does not change the exit code.

## Diagnostics export (`DiagnosticsBundle`)

The zip holds `report.json` (app version, Mac model, chip, macOS, runtimes with version or problem, the game's library entry, last outcome, findings) and the five most recent launch folders. Only `launch.json`, `stdout.log` and `stderr.log` are copied from each (`LaunchLogDirectory.fileNames`), so anything else that ends up in a log folder is left out. Logs over 1 MB keep their first and last 512 KB with a note in between. Everything is redacted again with the current `Redactor`, so improvements to redaction also cover older logs. JSON is written without escaped slashes (`\/`), so the home folder rule can turn paths into `~`. The zip is made with `NSFileCoordinator`'s `forUploading` option, which needs no extra tool or dependency. The app only saves the file where the user chooses; it never uploads it (FR-DIAG-05).

