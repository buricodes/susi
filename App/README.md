# App

The app's entry point (ADR 0009): a Swift package with one executable target, `Susi`, and the bundle's `Info.plist`. All screens and their logic live in `Packages/LibraryFeature`; this package only creates the window and the Settings window and hands them an `AppModel`.

* Open `App/Package.swift` in Xcode to run and debug.
* `make app` builds `build/Susi.app`; `make run` builds and opens it.
* When run with `swift run` there is no app bundle, so the app makes itself a regular, foreground app at start up.

The name `Susi` and bundle identifier `dev.susi.app` are working names until the project is named (`docs/LICENSING.md` section 5 on trademarks applies).
