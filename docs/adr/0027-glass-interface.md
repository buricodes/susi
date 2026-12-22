# ADR 0027: A dark glass interface

* **Status:** Accepted, to be reviewed by the maintainer
* **Date:** 2026 11 29
* **Deciders:** maintainer (buricodes), who designed the look in Claude Design and asked for it to be built
* **Related requirements:** FR-APP-02 to FR-APP-06, NFR-ACC-01, NFR-ACC-02, `docs/UI_CONTENT.md`, ADR 0023
* **Supersedes:** the look, window and font parts of ADR 0023; its cover art decision still holds

## Context

The maintainer replaced the retro design with a dark one: translucent "glass" panels over a softly lit background, a sidebar with the stores and the games in progress, a Library page that opens with the game to jump back into, and a game page that shows every setting on one scrolling page instead of tabs. The design was made from `docs/UI_CONTENT.md` and adds nothing Susi does not already know, except a "Popular games to get" section, which needs a source of game names and cover art.

## Decision

* **Look:** `Glass` holds the colours, fonts and surfaces; `GlassButtonStyle`, `GlassChoice`, `GlassCheckbox` (a switch), `GlassPicker`, `GlassPanel`, `GlassGroup`, `GlassNotice` and `GlassDialog` replace the retro controls with the same jobs, and `GlassIcon` uses SF Symbols instead of drawn pixel icons. Text uses the system font, so the bundled Pixelify Sans is removed.
* **Window:** the macOS title bar stays hidden but its standard buttons are kept. The sidebar has a curved notch cut from its top-left corner (`NotchedRectangle`) so the buttons sit in empty space, and the Library hero has one in its top-right corner holding the search box. The sidebar's header can be dragged to move the window. The in-window File, View, Game and Help menus and the status bar are gone: their commands are in the sidebar, the Library header and the game page, the status summary is at the bottom of the sidebar, and Welcome stays in the macOS Help menu.
* **Library:** a header with search, Find Steam Games and Add Game; a large panel for one game with up to four recently played games beside it (`LibraryHighlights`: running games first, then games that need attention, busy games and the latest good run); then the games with filter, sort and icons or list.
* **Game page:** a banner with the game's Steam header art, status and Play, Stop or Try Another Setup, then the existing groups as cards in two columns.
* **Installed page:** opens with a showcase (`InstalledShowcase`, added 2026 12 13 at the maintainer's request, after a store-page mockup): a strip of square covers for the installed games, the selected one larger, over that game's Steam hero art, with its status, store, Steam summary and play time, and Play, Stop, Install or Game Details. The page's colour comes from the game's own art (`ArtworkTint`: the average colour of the hero image, made more vivid). Prices, sales and wishlists from the mockup are left out because Susi is not a store. The showcase fills the page area as a box matching the sidebar (same window margin, corner radius and border), with the game's colour glowing inside its edges; the strip replaces the grid of installed games. Scrolling up or down over it moves to the previous or next game, so the strip slides sideways (one game per mouse wheel notch, or per 60 points of trackpad travel, with momentum ignored).
* **Popular games** were left out at first and are now decided in ADR 0028.
* The interface is dark only. The window background is macOS's own translucent material (`NSVisualEffectView`, blending with what is behind the window) instead of painted glows, at the maintainer's request.

## Consequences

* Susi looks like the maintainer's new design and every item in `docs/UI_CONTENT.md` is still shown.
* No new network requests, data or dependencies; one bundled font fewer.
* Controls are still drawn by Susi rather than standard macOS ones, so the keyboard and VoiceOver review asked for by NFR-ACC-01 still applies.
* Revisit when popular games get a source, or if users ask for a light mode.
