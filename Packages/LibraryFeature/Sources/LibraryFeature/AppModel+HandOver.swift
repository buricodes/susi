import CoreModels
import Foundation
import LaunchKit

extension AppModel {
    static let handOverPollInterval = Duration.seconds(2)

    func followHandOver(of entry: LibraryEntry, watchingFreezes: Bool) async -> Bool {
        guard entry.id != SteamClient.gameID, entry.steamAppID == nil,
            let wineprefix = try? await prefixes.prefix(for: entry.id)?.wineprefix
        else {
            return false
        }
        let paths = WindowsPath.programPrefixes(in: entry.gameFolder, wineprefix: wineprefix)
        let processes = WindowsProcessList()
        guard let running = try? await processes.programs(runningFrom: paths), !running.isEmpty else {
            return false
        }
        handedOverGames.insert(entry.id)
        defer { handedOverGames.remove(entry.id) }
        if activity(of: entry.id) != .stopping {
            activities[entry.id] = .running
        }
        if watchingFreezes {
            watchForFreezes(of: entry)
        }
        while let running = try? await processes.programs(runningFrom: paths), !running.isEmpty {
            try? await Task.sleep(for: Self.handOverPollInterval)
        }
        return true
    }

    func stopHandedOver(_ entry: LibraryEntry) {
        activities[entry.id] = .stopping
        Task {
            do {
                guard let wineprefix = try await prefixes.prefix(for: entry.id)?.wineprefix else {
                    return
                }
                try await healthyRuntime(for: entry.id).terminateProcesses(in: wineprefix)
            } catch {
                report(error)
            }
        }
    }
}
