# UpdateKit

Finds, checks and installs new versions of Susi (ADR 0038, `SECURITY.md` T5). Depends on `CoreModels` and on `RuntimeKit` for its verified downloads.

## Types

| Type | Purpose |
|---|---|
| `AppVersion` | Three numbers, compared as numbers, so 0.10.0 is newer than 0.9.0 |
| `ReleaseSource` | Reads the newest release's description and returns an `AppUpdate` when it is newer and runs on this macOS |
| `AppUpdate` | A description whose signature was correct |
| `UpdateInstaller` | Downloads the image, checks the app inside and swaps it with the installed one |
| `SignedUpdate` | Writes `update.json` and `update.json.sig` for a release |
| `UpdateError` | Errors with plain English messages |

## `update-signer`

A command for the maintainer, used by `Scripts/release.sh`. It is not part of the app.

* `update-signer create-key` makes the signing key, saves it in the Mac's Keychain and prints the public key. It never replaces a key.
* `update-signer public-key` prints the public key again.
* `update-signer sign <Susi.dmg> <version> <minimum macOS> <output folder>` reads notes from standard input, one on each line, and writes the two files.

The key is called "Susi update signing key" in Keychain Access. Keep a copy somewhere safe outside the repository: without it, installed copies cannot update themselves.

## Tests

The tests build tiny signed apps and disk images in a temporary folder and serve them from there. They use no network, no real key and never touch the installed Susi.
