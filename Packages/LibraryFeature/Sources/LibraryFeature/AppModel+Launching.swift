import CoreModels
import DiagnosticsKit
import Foundation
import LaunchKit
import PrefixKit
import RuntimeKit

extension AppModel {
    public func play(_ game: GameID) {
        guard let entry = entries.first(where: { $0.id == game }), !activity(of: game).isActive else {
            return
        }
        activities[game] = .preparing
        playedFor[game] = nil
        stoppedGames.remove(game)
        Task {
            if let appID = entry.steamAppID {
                await playSteamGame(entry, appID: appID)
            } else if entry.id == SteamClient.gameID {
                let d3dmetal = await steamWantsD3DMetal(starting: entry.executable.lastPathComponent)
                await run(SteamGameEntries.session(of: entry, d3dmetal: d3dmetal))
            } else {
                await run(entry)
            }
        }
    }

    public func stop(_ game: GameID) {
        guard activity(of: game) == .running else {
            return
        }
        if let epic = epicGames.first(where: { $0.gameID == game }) {
            stopEpicGame(epic)
            return
        }
        guard let entry = entries.first(where: { $0.id == game }) else {
            return
        }
        if entry.steamAppID != nil {
            stopSteamGame(entry)
            return
        }
        if game == SteamClient.gameID {
            stopSteamClient()
            return
        }
        if handedOverGames.contains(game) {
            stopHandedOver(entry)
            return
        }
        guard let supervisor = runningSupervisors[game] else {
            return
        }
        activities[game] = .stopping
        Task {
            do {
                _ = try await supervisor.stop(game)
            } catch {
                report(error)
            }
        }
    }

    func run(_ entry: LibraryEntry) async {
        await run(entry, performanceOverlay: showsPerformanceOverlay(entry.id))
    }

    func run(_ entry: LibraryEntry, performanceOverlay: Bool) async {
        do {
            let runtime = try await healthyRuntime(for: entry.id)
            await applyWorkarounds(for: entry)
            var launched = entry
            launched.arguments = await launchArguments(for: entry)
            let profile = try UserProfileBuilder.validatedProfile(
                for: launched, runtimeID: runtime.id, programArguments: programArguments(for: entry))
            let supervisor = try supervisor(for: runtime)
            let request = LaunchRequest(
                gameID: entry.id, profile: profile, gameFolder: entry.gameFolder,
                showsPerformanceOverlay: performanceOverlay, dlssPrograms: await dlssPrograms(startedBy: entry),
                opensFromDesktop: entry.kind == .app)
            let game = entry.id
            let start = try await supervisor.launch(request) { [weak self] phase in await self?.show(phase, for: game) }
            switch start {
            case .finished(let outcome, let logs):
                lastLaunches[entry.id] = LaunchSummary(logs: logs, outcome: nil)
                let followed = await followHandOver(of: entry, watchingFreezes: true)
                await finish(entry.id, outcome: endedOutcome(outcome, followed: followed, of: entry.id), logs: logs)
            case .running(let logs):
                await followRun(of: entry, with: supervisor, logs: logs)
            }
        } catch {
            fail(entry.id, with: error)
        }
        if entry.id == SteamClient.gameID {
            await steamClientSessionEnded()
        }
    }

    private func followRun(of entry: LibraryEntry, with supervisor: LaunchSupervisor, logs: URL) async {
        runningSupervisors[entry.id] = supervisor
        defer { runningSupervisors[entry.id] = nil }
        activities[entry.id] = .running
        lastLaunches[entry.id] = LaunchSummary(logs: logs, outcome: nil)
        let started = ContinuousClock.now
        if entry.id == SteamClient.gameID {
            watchSteamUpdate(of: entry)
        } else {
            watchForFreezes(of: entry)
        }
        if let outcome = await supervisor.waitForCompletion(of: entry.id) {
            let followed = await followHandOver(of: entry, watchingFreezes: false)
            playedFor[entry.id] = .now - started
            await finish(entry.id, outcome: endedOutcome(outcome, followed: followed, of: entry.id), logs: logs)
        }
    }

    private func endedOutcome(_ outcome: LaunchOutcome, followed: Bool, of game: GameID) -> LaunchOutcome {
        followed && activity(of: game) == .stopping ? .stoppedByUser : outcome
    }

    func fail(_ game: GameID, with error: any Error) {
        guard let error = error as? any UserFacingError else {
            activities[game] = .failed(message: "\(error)", suggestions: [])
            return
        }
        activities[game] = .failed(message: error.userMessage, suggestions: error.suggestedActions.map(\.title))
    }

    func show(_ phase: LaunchPhase, for game: GameID) {
        switch phase {
        case .creatingEnvironment:
            activities[game] = .settingUpEnvironment
        case .updatingEnvironment:
            activities[game] = .updatingEnvironment
        case .installingComponent(let component):
            activities[game] = .installingComponent(component)
        case .startingGame:
            activities[game] = .preparing
        }
    }

    func finish(_ game: GameID, outcome: LaunchOutcome, logs: URL) async {
        let errorLog = LaunchLogDirectory(url: logs).standardError
        let findings = await Task.detached { LogClassifier.findings(inLogAt: errorLog) }.value
        activities[game] = .finished(outcome)
        lastLaunches[game] = LaunchSummary(logs: logs, outcome: outcome, findings: findings)
    }

    func healthyRuntime(for game: GameID? = nil) async throws -> WineRuntime {
        await refreshRuntimes()
        if let chosen = entries.first(where: { $0.id == game })?.runtimeInstallation {
            return try healthyRuntime(at: chosen)
        }
        let isPreferred = { (status: RuntimeManager.Status) in status.installation == self.settings.preferredRuntime }
        let preferredFirst = runtimeStatuses.filter(isPreferred) + runtimeStatuses.filter { !isPreferred($0) }
        for status in preferredFirst {
            if case .healthy = status.health {
                return makeRuntime(status.installation)
            }
        }
        if case .unhealthy(let error) = runtimeStatuses.first?.health {
            throw LaunchError.runtimeUnavailable(error)
        }
        throw LaunchError.runtimeUnavailable(
            .missingFiles(path: settings.runtimeSearchFolders.map(\.path).joined(separator: ", ")))
    }

    func healthyRuntime(at installation: URL) throws -> WineRuntime {
        guard let status = runtimeStatuses.first(where: { $0.installation == installation }) else {
            throw LaunchError.runtimeUnavailable(.missingFiles(path: installation.path))
        }
        if case .unhealthy(let error) = status.health {
            throw LaunchError.runtimeUnavailable(error)
        }
        return makeRuntime(installation)
    }

    func makeRuntime(_ installation: URL) -> WineRuntime {
        WineRuntime(installation: installation, d3dmetal: importedD3DMetal)
    }

    func supervisor(for runtime: WineRuntime) throws -> LaunchSupervisor {
        if let existing = supervisors[runtime.installation] {
            return existing
        }
        let supervisor = LaunchSupervisor(
            runtime: runtime, prefixes: prefixes,
            components: VerifiedDownloader(cacheFolder: environment.downloadsFolder),
            logsRoot: environment.logsFolder, redactor: try makeRedactor())
        supervisors[runtime.installation] = supervisor
        return supervisor
    }

    func makeRedactor() throws -> Redactor {
        try Redactor(
            homeDirectory: environment.homeFolder, userName: environment.userName,
            environment: ProcessInfo.processInfo.environment)
    }
}
