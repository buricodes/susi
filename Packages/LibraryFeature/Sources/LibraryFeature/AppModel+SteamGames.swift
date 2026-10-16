import CoreModels
import Foundation
import LaunchKit

extension AppModel {
    static let steamClientPollInterval = Duration.milliseconds(200)

    public func findSteamGames() async {
        guard hasSteam else {
            return
        }
        do {
            guard let wineprefix = try await prefixes.prefix(for: SteamClient.gameID)?.wineprefix else {
                return
            }
            let games = await Task.detached { SteamLibrary.installedGames(in: wineprefix) }.value
            let known = Set(entries.compactMap(\.steamAppID))
            let active = Set(entries.map(\.id).filter { activity(of: $0).isActive })
            let merged = SteamGameEntries.merged(entries, with: games, catalogue: catalogue, keeping: active)
            guard merged != entries else {
                return
            }
            entries = merged
            saveLibrary()
            await adviseSteam(about: games.filter { !known.contains($0.appID) })
        } catch {
            report(error)
        }
    }

    func followRunningSteam() {
        guard hasSteam else {
            return
        }
        Task { await followSteamClientOutsideSusi() }
        for entry in entries where entry.steamAppID != nil {
            Task { await followSteamGameIfRunning(entry) }
        }
    }

    func playSteamGame(_ entry: LibraryEntry, appID: Int) async {
        do {
            let steam = try await steamController()
            if try await !steam.isRunning(installFolder: entry.gameFolder) {
                try await startInSteam(entry, appID: appID, with: steam)
            }
            try await follow(entry, with: steam)
        } catch {
            fail(entry.id, with: error)
        }
    }

    func stopSteamGame(_ entry: LibraryEntry) {
        activities[entry.id] = .stopping
        Task {
            do {
                try await steamController().stop(installFolder: entry.gameFolder)
            } catch {
                report(error)
            }
        }
    }

    func stopSteamClient() {
        activities[SteamClient.gameID] = .stopping
        Task {
            do {
                let steam = try await steamController()
                if await askToQuit(steam), try await steam.waitUntilClientClosed(limit: SteamController.shutdownLimit) {
                    return
                }
                if let supervisor = runningSupervisors[SteamClient.gameID] {
                    _ = try await supervisor.stop(SteamClient.gameID)
                }
                try await steam.forceStopClient()
            } catch {
                report(error)
            }
        }
    }

    private func askToQuit(_ steam: SteamController) async -> Bool {
        do {
            try await steam.requestShutdown()
            return true
        } catch {
            return false
        }
    }

    func steamClientSessionEnded() async {
        await followSteamClientOutsideSusi()
        await findSteamGames()
    }

    private func startInSteam(_ entry: LibraryEntry, appID: Int, with steam: SteamController) async throws {
        activities[entry.id] = .startingInSteam
        let arguments = await launchArguments(for: entry)
        if try await steam.isClientRunning() || activity(of: SteamClient.gameID).isActive {
            try await waitForSteamClient()
            try await steam.requestLaunch(appID: appID, arguments: arguments)
        } else {
            try await startSteamClient(adding: SteamClient.launchArguments(for: appID) + arguments)
        }
        guard try await steam.waitUntilRunning(installFolder: entry.gameFolder) else {
            throw SteamError.gameDidNotStart(appID: appID)
        }
    }

    private func startSteamClient(adding arguments: [String]) async throws {
        guard var client = entries.first(where: { $0.id == SteamClient.gameID }) else {
            throw SteamError.notSetUp
        }
        client.arguments += arguments
        activities[SteamClient.gameID] = .preparing
        Task { await run(client) }
        try await waitForSteamClient()
    }

    private func waitForSteamClient() async throws {
        while activity(of: SteamClient.gameID).isActive, activity(of: SteamClient.gameID) != .running {
            try await Task.sleep(for: Self.steamClientPollInterval)
        }
        guard activity(of: SteamClient.gameID) == .running else {
            throw SteamError.clientDidNotStart
        }
    }

    private func follow(_ entry: LibraryEntry, with steam: SteamController) async throws {
        activities[entry.id] = .running
        watchForFreezes(of: entry)
        try await steam.waitUntilClosed(installFolder: entry.gameFolder)
        activities[entry.id] = .closed
    }

    private func followSteamGameIfRunning(_ entry: LibraryEntry) async {
        do {
            let steam = try await steamController()
            guard !activity(of: entry.id).isActive, try await steam.isRunning(installFolder: entry.gameFolder) else {
                return
            }
            try await follow(entry, with: steam)
        } catch {
            report(error)
        }
    }

    private func followSteamClientOutsideSusi() async {
        do {
            let steam = try await steamController()
            guard !activity(of: SteamClient.gameID).isActive, try await steam.isClientRunning() else {
                return
            }
            activities[SteamClient.gameID] = .running
            _ = try await steam.waitUntilClientClosed()
            activities[SteamClient.gameID] = .closed
        } catch {
            report(error)
        }
    }

    private func steamController() async throws -> SteamController {
        guard let prefix = try await prefixes.prefix(for: SteamClient.gameID) else {
            throw SteamError.notSetUp
        }
        return SteamController(
            runtime: try await healthyRuntime(for: SteamClient.gameID), wineprefix: prefix.wineprefix)
    }
}
