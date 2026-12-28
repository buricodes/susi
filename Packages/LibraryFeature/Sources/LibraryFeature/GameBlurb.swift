import Foundation
import LaunchKit

struct GameBlurb: Equatable {
    var summary: String?
    var genres: [String] = []
    var screenshots: [SteamScreenshot] = []
}

@MainActor
private enum LoadedStorePages {
    static var pages: [Int: Task<SteamStorePage?, Never>] = [:]
    static var antiCheat: [Int: SteamAntiCheat] = [:]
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

    func storePage(appID: Int) async -> SteamStorePage? {
        let loading =
            LoadedStorePages.pages[appID]
            ?? Task {
                guard let address = SteamStorePage.address(appID: appID),
                    let data = await StoreArtwork.download(address)
                else {
                    return nil
                }
                return SteamStorePage.read(data, appID: appID)
            }
        LoadedStorePages.pages[appID] = loading
        let page = await loading.value
        if page == nil {
            LoadedStorePages.pages[appID] = nil
        }
        return page
    }

    func kernelAntiCheat(appID: Int) async -> SteamAntiCheat? {
        if let known = LoadedStorePages.antiCheat[appID] {
            return known
        }
        guard let address = SteamAntiCheat.pageAddress(appID: appID), let data = await StoreArtwork.download(address)
        else {
            return nil
        }
        let found = await Task.detached { SteamAntiCheat.readKernelLevel(data) }.value
        LoadedStorePages.antiCheat[appID] = found
        return found
    }

    func freeSpace() -> Int64? {
        let values = try? environment.homeFolder.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        return values?.volumeAvailableCapacityForImportantUsage
    }
}
