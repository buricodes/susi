# ADR 0031: Ordinary Windows apps beside games

* **Status:** Accepted, to be reviewed
* **Date:** 2026 12 24
* **Deciders:** maintainer (buricodes), who asked for an Apps section on 2026-12-24
* **Related requirements:** FR-APPS-01 to FR-APPS-05, ADR 0015, ADR 0016, ADR 0028

## Context

Wine runs many ordinary Windows apps, and Susi could already start one from the Developer page. Three things got in the way: `.msi` installers could not be chosen, apps built on Electron opened as a blank window or closed at once, and an app left idle for a minute was reported as frozen.

## Options considered

1. **Leave apps on the Developer page.** No work, but the problems above stay and everything is called a game.
2. **A separate Apps page using the same environments, installer and launch pipeline**, with a kind stored on each library entry.

## Decision

Option 2.

* A library entry is a game or an app. Entries saved before this change are games.
* `.msi` files are opened with Wine's `msiexec`. Its "restart needed" code counts as success for `.msi` files only.
* After an installer ends, programs in the Windows user's `AppData/Local` are offered too, except in `Temp`, because many apps install there.
* Apps are opened with Wine's `start /wait /unix`, as Windows opens a program from its desktop. Susi reads a launched program's output through a pipe so that it can redact the logs, and Electron stops with `open EBADF` when it is handed that pipe. Wine's own messages still reach the log. An app's own console output does not.
* An app with Chromium's files beside it, or in an `app-` version folder, uses DXMT and gets `--in-process-gpu`. Without it the window stays blank. The option is added at launch and not saved.
* Apps are not watched for freezes and do not record a good run, because an idle app uses no processor time.
* Stopping an app is called Force Quit, because it closes the app without saving.

## Consequences

* Checked on 2026-12-24: through Susi's code, the 7-Zip 26.06 `.msi` installed on `wine-cx26.3-r5`, its wizard appeared and cancelling it removed the environment, and a page drew in Electron 45.8.2 on `wine-cx26.3-r5` and `wine-11.0-dxmt-exports`. This says nothing about any other app.
* Not tested: Microsoft Office, Adobe apps, WebView2, and apps that update themselves into a new version folder.
* Apps that install drivers, and Microsoft Store apps, are not supported.
* Apps cannot be chosen in Finder's Open With.
