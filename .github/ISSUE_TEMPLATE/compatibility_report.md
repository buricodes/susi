---
name: Compatibility report
about: Report how a game runs on your configuration
labels: compatibility
---

## Game

* Name:
* Store and store id (for example Steam app id):
* Game version:

## Configuration

* Mac model, chip and RAM:
* macOS version and build:
* App version or commit:
* Runtime and version:
* Profile id and version (or "custom"):
* Graphics backend (and per program exceptions):
* Apple Game Porting Toolkit version, if the game used D3DMetal:

## Test checklist (see docs/TESTING.md)

* [ ] Installs or imports through the app
* [ ] Launches to main menu (time taken: )
* [ ] Gameplay for 15 minutes
* [ ] Save, quit and reload save
* [ ] Keyboard and mouse
* [ ] Controller (if supported)
* [ ] Audio
* [ ] Windowed and full screen
* [ ] Clean exit

## Suggested status

Verified / Partially working / Known issues / Incompatible

## Issues observed

## Performance notes

## Setup and diagnostics

* Check `docs/COMPATIBILITY.md` first: if the game is listed, say whether your result agrees.
* If the game ran well, attach the zip from **Game Details, Share Setup…**: a draft profile and test record with your Mac, runtime and graphics filled in. Fill in its "Fill in" notes first.
* If it did not, attach the zip from **Game Details, Export Diagnostics…**. Both are redacted, but check them for anything private before uploading.
