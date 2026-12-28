# ADR 0038: Susi updates itself

* **Status:** Accepted, to be reviewed
* **Date:** 2026 12 28
* **Deciders:** maintainer (buricodes)
* **Related requirements:** `SECURITY.md` T5 and T11, ROADMAP P4.3 and P5.3, ADR 0037

## Context

People who installed Susi do not hear about new versions. `SECURITY.md` T5 asks for a signed update framework, such as Sparkle, and for a Developer ID signature with notarisation. The project has no Apple Developer ID yet.

## Decision

`UpdateKit` does the work, without a new dependency.

* Each release carries `Susi.dmg`, `update.json` (version, SHA 256, minimum macOS, short notes) and `update.json.sig`, an Ed25519 signature. The public key is in `App/Info.plist` as `SusiUpdatePublicKey`; a copy of Susi without it shows nothing about updates. The private key is only in the maintainer's Keychain.
* Susi asks GitHub for the newest `update.json` once a day, unless the user turns that off. The request says nothing about the user or their games.
* Nothing is installed until the user chooses Update. Susi then downloads the image, compares its fingerprint, and checks the app's code signature, identifier and version.
* The new app is copied beside the old one and swapped in by renaming. If the swap fails, the old app goes back. Susi never asks for administrator rights; where it cannot write, it says so.
* Older or equal versions are never offered, so an old signed file cannot be used to go back.

## Alternatives

* **Sparkle.** Well tested, but a large dependency with helper programs, for one app and one download location. Look at it again if delta updates or several channels are needed.
* **Only the Terminal command (ADR 0037).** Stays as the other way to update, but people must remember to run it.

## Consequences

* During the alpha, updates have no Developer ID signature: the Ed25519 signature proves that the maintainer made the update, but Apple has not checked it. The maintainer accepted this on 2026 12 28, and Apple's checks come later. `SECURITY.md` T5 says so.
* Someone who takes over the GitHub account cannot make Susi install their file without the signing key.
* If the key is lost, installed copies cannot update themselves again and people must use the Terminal command. The maintainer keeps a backup outside the repository.
* Version 0.2.1 and older have no updater. Their users run the Terminal command once.
