import Foundation
import LaunchKit

struct GameBlurb: Equatable {
    var summary: String?
    var genres: [String] = []
    var screenshots: [URL] = []
}

@MainActor
private enum LoadedStorePages {
    static var pages: [Int: SteamStorePage] = [:]
}

extension AppModel {
    func blurb(of item: LibraryItem) async -> GameBlurb {
        var blurb = GameBlurb()
        if case .epic(let game) = item {
            blurb.summary = game.summary
        }
        if let appID = item.steamAppID {
            blurb.summary = await steamDetails(appID: appID)?.summary
            blurb.genres = ownedSteamGames.first { $0.appID == appID }?.facts.genres ?? []
        }
        guard let appID = item.storePageAppID, let page = await storePage(appID: appID) else {
            return blurb
        }
        blurb.summary = blurb.summary ?? page.summary
        blurb.genres = blurb.genres.isEmpty ? page.genres : blurb.genres
        blurb.screenshots = page.screenshots
        return blurb
    }

    private func storePage(appID: Int) async -> SteamStorePage? {
        if let page = LoadedStorePages.pages[appID] {
            return page
        }
        guard let address = SteamStorePage.address(appID: appID), let data = await StoreArtwork.download(address),
            let page = SteamStorePage.read(data, appID: appID)
        else {
            return nil
        }
        LoadedStorePages.pages[appID] = page
        return page
    }
}
