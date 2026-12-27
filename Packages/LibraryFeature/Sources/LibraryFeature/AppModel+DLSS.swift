import CoreModels
import Foundation
import LaunchKit
import RuntimeKit

enum DLSSAvailability {
    case unavailable
    case needsNewImport
    case available
}

extension AppModel {
    static let dlssMinimumSystem = OperatingSystemVersion(majorVersion: 26, minorVersion: 0, patchVersion: 0)

    func usesDLSS(_ game: GameID) -> Bool {
        settings.dlssGames.contains(game)
    }

    func setDLSS(_ isOn: Bool, for game: GameID) {
        guard isOn != usesDLSS(game) else {
            return
        }
        settings.dlssGames = isOn ? settings.dlssGames + [game] : settings.dlssGames.filter { $0 != game }
        save(settings, named: AppSettings.name)
    }

    func dlssAvailability(for entry: LibraryEntry) async -> DLSSAvailability {
        guard !ClientSetup.isClient(entry.id), ProcessInfo.processInfo.isOperatingSystemAtLeast(Self.dlssMinimumSystem),
            let importedD3DMetal,
            let owner = graphicsOwner(of: entry), await !dlssPrograms(of: [entry], startedBy: owner).isEmpty
        else {
            return .unavailable
        }
        return importedD3DMetal.hasDLSS ? .available : .needsNewImport
    }

    func dlssPrograms(startedBy owner: LibraryEntry) async -> Set<String> {
        guard importedD3DMetal?.hasDLSS == true else {
            return []
        }
        let games = entries.filter { usesDLSS($0.id) && graphicsOwner(of: $0)?.id == owner.id }
        return await dlssPrograms(of: games, startedBy: owner)
    }

    private func graphicsOwner(of entry: LibraryEntry) -> LibraryEntry? {
        entry.steamAppID == nil ? entry : entries.first { $0.id == SteamClient.gameID }
    }

    private func dlssPrograms(of games: [LibraryEntry], startedBy owner: LibraryEntry) async -> Set<String> {
        let folders = games.map(\.gameFolder)
        let names = await Task.detached { folders.reduce(into: Set()) { $0.formUnion(DLSSPrograms.names(in: $1)) } }
            .value
        return names.filter { name in
            let choice = owner.programBackends?.first { $0.key.caseInsensitiveCompare(name) == .orderedSame }?.value
            return GraphicsConfiguration.isSafeProgramName(name)
                && (choice ?? owner.effectiveGraphicsBackend) == .d3dmetal
        }
    }
}
