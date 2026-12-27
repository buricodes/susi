import CoreModels
import Foundation
import LaunchKit

extension AppModel {
    static let installAnswerLimit = Duration.seconds(600)

    public var downloads: [StoreDownload] {
        StoreDownload.merged(steamDownloads, asked: askedSteamInstalls)
    }

    func download(of item: LibraryItem) -> StoreDownload? {
        item.steamAppID.flatMap { appID in downloads.first { $0.appID == appID } }
    }

    public func installSteamGame(_ appID: Int) {
        guard askedSteamInstalls[appID] == nil else {
            return
        }
        askedSteamInstalls[appID] = .openingSteam
        Task {
            guard await openInSteam(SteamClient.installArguments(for: appID)) else {
                askedSteamInstalls[appID] = nil
                return
            }
            askedSteamInstalls[appID] = .waitingForAnswer
            try? await Task.sleep(for: Self.installAnswerLimit)
            askedSteamInstalls[appID] = nil
        }
    }

    func showInSteam(_ download: StoreDownload) {
        let arguments =
            download.needsAnswer ? SteamClient.showWindowArguments : SteamClient.showDownloadsArguments
        Task { await openInSteam(arguments) }
    }

    func followSteamDownloads(isSteamRunning: Bool) async {
        guard let wineprefix = try? await prefixes.prefix(for: SteamClient.gameID)?.wineprefix else {
            return
        }
        let found = await Task.detached {
            SteamContentLog.downloads(in: wineprefix, isSteamRunning: isSteamRunning)
        }.value
        let ended = Set(steamDownloads.map(\.appID)).subtracting(found.map(\.appID))
        if steamDownloads != found {
            steamDownloads = found
        }
        for appID in found.map(\.appID) where askedSteamInstalls[appID] != nil {
            askedSteamInstalls[appID] = nil
        }
        if !isSteamRunning, askedSteamInstalls.values.contains(.waitingForAnswer) {
            askedSteamInstalls = askedSteamInstalls.filter { $0.value != .waitingForAnswer }
        }
        if !ended.isEmpty {
            await findSteamGames()
        }
    }
}
