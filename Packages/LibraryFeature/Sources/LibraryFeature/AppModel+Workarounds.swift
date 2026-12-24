import CoreModels
import Foundation
import LaunchKit
import PrefixKit

extension AppModel {
    func programArguments(for entry: LibraryEntry) -> [String: [String]] {
        if ClientSetup.isClient(entry.id) {
            return catalogue.programArguments
        }
        let profile = catalogue.profiles.first { $0.profileID == entry.catalogueProfileID }
        return profile?.document.launch?.programArguments ?? [:]
    }

    func applyWorkarounds(for entry: LibraryEntry) async {
        guard let profileID = entry.catalogueProfileID,
            let workarounds = catalogue.profiles.first(where: { $0.profileID == profileID })?.workarounds,
            !workarounds.isEmpty
        else {
            return
        }
        let owner = entry.steamAppID == nil ? entry.id : SteamClient.gameID
        do {
            guard let wineprefix = try await prefixes.prefix(for: owner)?.wineprefix else {
                return
            }
            try await Task.detached { try GameSettingWorkarounds.apply(workarounds, in: wineprefix) }.value
        } catch {
            report(error)
        }
    }
}
