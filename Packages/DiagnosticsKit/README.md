# DiagnosticsKit

Logging, redaction and per launch log files (roadmap item P1.3; FR-LCH-04, FR-DIAG-01; `SECURITY.md` threat T6). Depends only on `CoreModels`.

Every log line the app writes passes through a `Redacting` value first (`CLAUDE.md` golden rule 8).

## Types

| Type | Purpose |
|---|---|
| `Redacting` | Protocol with one method, `redact(_:)`. Other modules depend on this, so tests can use simple fakes |
| `Redactor` | The real redactor, built from the user's home directory, user name and environment |
| `RedactedLogger` | Writes to the macOS unified log (`os.Logger`) after redacting. Marks the already redacted text as public so it is readable in Console |
| `LaunchLogDirectory` | Creates `<root>/<game id>/<UTC timestamp>/` for one launch, with `stdout.log` and `stderr.log` paths |
| `RedactedLogWriter` | Actor that writes process output to a file, redacting complete lines, with a size limit (64 MB by default) |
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
* **Size limit.** A broken game can print the same error hundreds of thousands of times a minute (seen on 2026-10-14 with a Chromium based game on wined3d). Each log stops at 64 MB with a final line saying so, and the launcher (LaunchKit) buffers at most 256 chunks of output in memory. Before this, Susi kept every unwritten chunk and grew to over 100 GB.
* **Fast patterns.** The rules for sensitive names and email addresses only start matching at the beginning of a word. Without that, the regular expression engine retried from every letter, and redaction managed only about 1 MB a second.
* **Non UTF-8 output.** Windows programs can print bytes that are not valid UTF-8. Such lines are read as ISO Latin 1, which accepts every byte, so nothing is lost or crashes.
* **Safe folder names.** A game ID becomes a folder name, so `LaunchLogDirectory` only accepts it through `CoreModels.SafePathComponent`, which rejects empty names, `.`, `..`, slashes, backslashes, colons and control characters. That keeps every log inside the chosen root (`SECURITY.md` section 2.8).
* **No overwriting.** Each launch gets a new folder named to the millisecond; if it already exists, creation fails instead of mixing two launches' logs.

## Tests

Synthetic data only, never real tokens (`SECURITY.md` section 2.9). The pretend user is `testuser`.
