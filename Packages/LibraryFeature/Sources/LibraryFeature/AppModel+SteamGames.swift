import CoreModels
import Foundation
import LaunchKit

extension AppModel {
    static let steamClientPollInterval = Duration.milliseconds(200)
    static let storeLibraryPollInterval = Duration.seconds(30)

    public func findSteamGames() async {
        guard hasSteam else {
            return
        }
        do {
            guard let wineprefix = try await prefixes.prefix(for: SteamClient.gameID)?.wineprefix else {
                return
            }
            let (games, owned) = await Task.detached {
                (SteamLibrary.installedGames(in: wineprefix), SteamLibrary.ownedGames(in: wineprefix))
            }.value
            ownedSteamGames = owned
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

    public func followStoreLibraries() async {
        repeat {
            await findSteamGames()
            await findEpicGames()
            try? await Task.sleep(for: Self.storeLibraryPollInterval)
        } while isAnyStoreOpen && !Task.isCancelled
    }

    private var isAnyStoreOpen: Bool {
        activity(of: SteamClient.gameID).isActive || activity(of: EpicGamesLauncher.gameID).isActive
    }

    public var uninstalledSteamGames: [OwnedSteamGame] {
        let installed = Set(entries.compactMap(\.steamAppID))
        return ownedSteamGames.filter { !installed.contains($0.appID) }
    }

    public func openSteamStore(_ appID: Int) {
        Task { await openInSteam(SteamClient.storeArguments(for: appID)) }
    }

    @discardableResult
    func openInSteam(_ arguments: [String]) async -> Bool {
        do {
            let steam = try await steamController()
            if activity(of: SteamClient.gameID).isActive {
                try await waitForSteamClient()
            }
            if try await !steam.isClientRunning() {
                try await startSteamClient(adding: [], d3dmetal: false, overlay: false)
            }
            try await steam.requestOpenInWindow(arguments)
            return true
        } catch {
            report(error)
            return false
        }
    }

    func playSteamGame(_ entry: LibraryEntry, appID: Int) async {
        do {
            let steam = try await steamController()
            let wasRunning = try await steam.isRunning(installFolder: entry.gameFolder)
            if !wasRunning {
                try await startInSteam(entry, appID: appID, with: steam)
            }
            let started = ContinuousClock.now
            try await follow(entry, with: steam)
            if !wasRunning, !stoppedGames.contains(entry.id) {
                playedFor[entry.id] = .now - started
            }
        } catch {
            fail(entry.id, with: error)
        }
    }

    func stopSteamGame(_ entry: LibraryEntry) {
        stoppedGames.insert(entry.id)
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
        await applyWorkarounds(for: entry)
        let arguments = await launchArguments(for: entry)
        let wantsD3DMetal = await steamWantsD3DMetal(starting: entry.executable.lastPathComponent)
        var isSteamRunning = try await steam.isClientRunning() || activity(of: SteamClient.gameID).isActive
        if isSteamRunning, try await steamSessionNeedsRestart(forD3DMetal: wantsD3DMetal) {
            if let other = entries.first(where: {
                $0.steamAppID != nil && $0.id != entry.id && activity(of: $0.id).isActive
            }) {
                throw SteamError.restartBlocked(runningGame: other.displayName)
            }
            stopSteamClient()
            _ = try await steam.waitUntilClientClosed(limit: SteamController.shutdownLimit)
            await waitUntilIdle(SteamClient.gameID)
            isSteamRunning = false
        }
        if isSteamRunning {
            try await waitForSteamClient()
            try await steam.requestLaunch(appID: appID, arguments: arguments)
        } else {
            try await startSteamClient(
                adding: SteamClient.launchArguments(for: appID) + arguments, d3dmetal: wantsD3DMetal,
                overlay: showsPerformanceOverlay(entry.id))
        }
        guard try await steam.waitUntilRunning(installFolder: entry.gameFolder) else {
            throw SteamError.gameDidNotStart(appID: appID)
        }
    }

    func steamWantsD3DMetal(starting program: String) async -> Bool {
        guard let client = entries.first(where: { $0.id == SteamClient.gameID }) else {
            return false
        }
        let perProgram = (try? await healthyRuntime(for: SteamClient.gameID))?.supportsPerProgramD3DMetal ?? false
        return SteamGameEntries.wantsD3DMetal(starting: program, client: client, perProgram: perProgram)
    }

    private func steamSessionNeedsRestart(forD3DMetal wanted: Bool) async throws -> Bool {
        guard let prefix = try await prefixes.prefix(for: SteamClient.gameID) else {
            return false
        }
        let runtime = try await healthyRuntime(for: SteamClient.gameID)
        guard runtime.usesD3DMetal, runtime.usesD3DMetal(in: prefix.wineprefix) == wanted else {
            return runtime.usesD3DMetal
        }
        guard wanted, let client = entries.first(where: { $0.id == SteamClient.gameID }) else {
            return false
        }
        return await runtime.dlssPrograms(in: prefix.wineprefix) != dlssPrograms(startedBy: client)
    }

    private func startSteamClient(adding arguments: [String], d3dmetal: Bool, overlay: Bool) async throws {
        guard let client = entries.first(where: { $0.id == SteamClient.gameID }) else {
            throw SteamError.notSetUp
        }
        var session = SteamGameEntries.session(of: client, d3dmetal: d3dmetal)
        session.arguments += arguments
        activities[SteamClient.gameID] = .preparing
        Task { await run(session, performanceOverlay: overlay) }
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
        playedFor[entry.id] = nil
        watchForFreezes(of: entry)
        try await steam.waitUntilClosed(installFolder: entry.gameFolder)
        activities[entry.id] = .closed
    }

    func followSteamGameIfRunning(_ entry: LibraryEntry) async {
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

    func followSteamClientOutsideSusi() async {
        do {
            let steam = try await steamController()
            guard !activity(of: SteamClient.gameID).isActive, try await steam.isClientRunning() else {
                return
            }
            activities[SteamClient.gameID] = .running
            if let client = entries.first(where: { $0.id == SteamClient.gameID }) {
                watchSteamUpdate(of: client)
            }
            _ = try await steam.waitUntilClientClosed()
            activities[SteamClient.gameID] = .closed
        } catch {
            report(error)
        }
    }

    func steamController() async throws -> SteamController {
        guard let prefix = try await prefixes.prefix(for: SteamClient.gameID) else {
            throw SteamError.notSetUp
        }
        return SteamController(
            runtime: try await healthyRuntime(for: SteamClient.gameID), wineprefix: prefix.wineprefix)
    }
}
