# ADR 0023: A retro interface with Steam's cached cover art

* **Status:** Superseded in part by ADR 0027: the look, window and font are replaced; the cover art decision still holds
* **Date:** 2026 10 26
* **Deciders:** maintainer (buricodes), who designed the look in Claude Design and chose: cover art from Steam's own cache, the full retro window, bundling Pixelify Sans, and building the new library features now
* **Related requirements:** FR-APP-02 to FR-APP-06, NFR-ACC-01, NFR-ACC-02, `docs/UI_CONTENT.md`, `SECURITY.md`, ADR 0009, ADR 0012

## Context

The first interface used standard macOS forms and lists. The maintainer wanted Susi to have its own character and designed a "classic PC" look (bevelled grey panels, a blue title bar, teal headers, a pixel font for headings, pixel icons) from `docs/UI_CONTENT.md`, which lists what Susi shows without saying how. The design also adds cover art, search, sorting, a choice of icons or a list, filters (Steam, other games, games that need attention), a list of running games and a status bar.

Three parts of it go beyond appearance:

* Cover art has to come from somewhere. Steam already downloads every game's art into its own cache inside Susi's Steam prefix.
* The design draws its own Windows style title bar with minimise, maximise and close, and its own menus inside the window.
* The heading font, Pixelify Sans, is not part of macOS.

## Options considered

1. **Cover art from Valve's website by app id.** Exactly what the design mock up does, but Susi would start making internet requests for every game, a privacy change.
2. **Cover art from Steam's cache (`Steam/appcache/librarycache/<app id>/`).** No network use; only Steam games have art, which the design already handles with coloured tiles.
3. **No cover art.**

For the window: keep the macOS title bar and menu bar with a retro inside, or hide the title bar and draw the design's own. For the font: bundle it, or use a font every Mac has.

## Decision

* **Cover art: option 2.** `SteamArtwork` in LaunchKit returns `library_600x900.jpg` (cover) or `library_hero.jpg` (page header) for an app id, looking in the app's cache folder and its immediate subfolders. It only ever reads those two file names, never Steam's configuration, login or session files, and refuses anything that resolves outside the cache folder through a link. Images are loaded off the main thread and kept in memory only. Games without art (the Steam client and games added by hand) show a tile in one of four colours with the game's own icon and name.
* **Window: the full retro window.** The macOS title bar is hidden (`hiddenTitleBar`, the standard buttons hidden) and Susi draws the blue title bar: dragging it moves the window, double clicking zooms, and its buttons minimise, zoom and close through `NSWindow`. File, View, Game and Help menus are drawn in the window. The macOS menu bar stays as it is, so standard shortcuts (Command W, Command M, Command Q, Command comma) keep working.
* **Font: bundle Pixelify Sans** (SIL Open Font Licence 1.1) in `App/Resources/Fonts` with its licence; `make app` copies the folder into the app, and `ATSApplicationFontsPath` makes macOS load it for Susi only. Body text uses Tahoma and logs use Courier New, both installed with macOS. Without the bundle (for example `swift run`) headings fall back to the system font.
* **The new features** (search, sort, icons or list, filters, running games, status bar) only use information Susi already has. Progress is shown as a moving stripe, never a percentage, because Susi does not know how far an installer or download has got.
* The interface is light only; the design has no dark version.

## Consequences

* Susi looks like the maintainer's design, and the information, actions and messages in `docs/UI_CONTENT.md` are all still there.
* No new network requests and no new data stored.
* Standard macOS controls are replaced by retro ones (`RetroButtonStyle`, `RetroChoice`, `RetroCheckbox`, `RetroPicker`, `RetroPanel`, `RetroGroup`, `RetroDialog`), so keyboard and VoiceOver behaviour needs the review that NFR-ACC-01 already asks for. Buttons, choices and checkboxes are real SwiftUI buttons with labels and selected states.
* Dialogs are drawn inside the window instead of as macOS sheets; file choosers and save panels stay native.
* If Steam changes its cache layout, games simply show tiles until `SteamArtwork` is updated.
* Revisit if users ask for dark mode or a native look, or if Valve's cache layout changes.
