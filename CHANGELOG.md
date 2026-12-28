# Changelog

What changed for people who use Susi, newest first. Versions follow [Semantic Versioning](https://semver.org): the last number goes up for fixes, the middle one for new features. While Susi is below 1.0, a middle number can also change how something works.

## Unreleased

### Added

* Ask AI… opens Claude Code with your question and the details filled in, or copies them for ChatGPT, Claude or Gemini.
* Problem reports can be sent by email as well as GitHub.
* A nine step tour shows where everything is the first time Susi opens. Help, Show Tour opens it again.

### Changed

* The tour replaces the welcome window. Importing DirectX 12 support stays in Preferences.

## 0.3.2 (2026-12-28)

### Added

* Click a screenshot on a game's page to see it large. Click it again to bring the game's own picture back.
* The page of a Steam game you have not installed, and of Epic games Susi can match to Steam, shows the storage it needs beside your free space, what it needs to run, players, controller support, age rating and who made it.
* A warning on those pages when a game uses anti cheat that may stop it working on a Mac.
* When a game crashes, freezes, cannot start or closes within two minutes, its page says what happened, which graphics setups were tried, what Susi found in the log and what to do next.
* Report a Problem… opens a filled in GitHub report in your browser. Susi removes your name and folders, shows you what it adds, and sends nothing itself.

### Fixed

* The sidebar highlights Steam, Epic Games or Rockstar while that store's page is open, instead of Library.

## 0.3.1 (2026-12-28)

### Added

* Susi can update itself. It looks for a new version once a day and asks before installing it.
* A Terminal command that installs or updates Susi.

### Changed

* Dialogs are see through and more compact.

## 0.2.1 (2026-12-28)

### Fixed

* Steam's sign in page appears in new installs. In 0.2.0 it stayed on its loading spinner. Existing setups are repaired the next time Steam is opened from Susi.
* Steam's first update is watched, and restarted if it gets stuck, also after Steam restarts itself.

## 0.2.0 (2026-12-28)

First public alpha.
