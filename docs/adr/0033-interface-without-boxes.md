# ADR 0033: An interface without boxes, with characters that step out

* **Status:** Accepted, to be reviewed by the maintainer
* **Date:** 2026 12 24
* **Deciders:** maintainer (buricodes), who approved the drawn design and asked for the rising characters
* **Related requirements:** FR-APP-02 to FR-APP-06, NFR-ACC-01, `SECURITY.md`, ADR 0023
* **Supersedes:** the panels, notches, Library page and game page parts of ADR 0027, and in ADR 0028 the Library layout and the rule that Epic games have no page

## Context

The maintainer found the glass interface too boxy: panels inside panels, each with an outline. Wine Runtimes also broke at the smallest window, because its columns had fixed widths. The translucent window itself was liked and stays.

## Decision

* **No boxes.** Content sits straight on the window. Space separates groups, and a thin line is used where space is not enough. Only dialogs, notices and controls keep a surface. The sidebar's curved notch and summary box are gone.
* **Library.** No page title. Search sits in a curved notch at the top left of the picture and lists up to five games below it. The notch gets narrower with the window. The picture changes game every 6 seconds, waiting while the pointer is on the panel beside it or the page is scrolling, with arrows and dots to change it by hand. Pointing at a "Ready to install" card shows its name, kind and description. A large picture of one installed game, with a panel in the game's own colours beside it and two screenshots below, then "Ready to install", then all games as wide cards.
* **Characters step out of the picture.** `CharacterCutout` separates the character from the hero art with Apple's Vision framework, on the Mac, with no new dependency. It is used only when the picture has one clear figure whose head is not cut off by the picture's edge (`CharacterOutline`), and the head always stays whole inside the card's width (`HeroPlacement`). Other pictures stay flat.
* **Installed is the game page.** The maintainer did not find the game page behind a button, so Installed shows it directly, with the installed games as small covers along the top. Scrolling over the covers changes game; scrolling elsewhere moves the page.
* **Cheap to scroll.** Card glows are small pictures made once (`SoftGlow`), shadows are drawn from plain shapes, pictures are decoded off the main thread, and pointing effects wait while the page moves.
* **A page for every game.** The hero art fills the top of the page and fades into the window. Epic games and Steam games that are not installed now open a page too (`StoreItemDetails`).
* **Steam's art for Epic games.** Epic's own pictures often have a logo printed on them. `SteamTwins` is a fixed list, shipped with Susi, that pairs some Epic titles with their Steam app id. Others use Epic's own picture. No game name is ever sent to look one up.
* **Text and screenshots from Steam's store page.** `SteamStorePage` asks `store.steampowered.com/api/appdetails` for the description, genres and screenshots of the game being shown. The request carries only the public app id. Screenshots are accepted only from Steam's image hosts. Since 2026 12 28 the same answer also gives the requirements and facts on the pages of store games (`SteamStoreDetails`).
* **Anti cheat warning.** Steam's data address leaves out anti cheat, so opening a store game's page also reads `store.steampowered.com/app/<app id>/` once and looks for Steam's kernel level anti cheat notice (`SteamAntiCheat`). Games that also need Secure Boot are shown as not expected to work. Others get a softer warning, because some, such as Grand Theft Auto V, still play offline. Susi only warns: it never blocks a game or works around anti cheat. If Steam changes the page, the warning is missing, so no warning is not a promise that a game works.
* **Every page works at 1000 by 640 points**, the smallest window. Lists use rows that open underneath instead of fixed columns.

## Consequences

* A new kind of network request: Steam's store sees the app id of a game that is being shown, together with the Mac's internet address, as with any web page. No account, name or library list is sent. Without a connection the pages still work, with less text and fewer pictures.
* The store address is public but not documented by Valve, so it may change. Susi then shows no description or screenshots.
* `SteamTwins` must be extended by hand.
* The cut out depends on the art, so new games should be looked at.
