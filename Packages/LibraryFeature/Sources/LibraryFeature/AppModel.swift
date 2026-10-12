import CoreModels
import DiagnosticsKit
import Foundation
import LaunchKit
import Observation
import PersistenceKit
import PrefixKit
import RuntimeKit

@MainActor
@Observable
public final class AppModel {
    public struct LaunchSummary: Sendable, Equatable {
        public let logs: URL
        public var outcome: LaunchOutcome?
    }

    public struct PendingRemoval: Sendable, Equatable {
        public let entry: LibraryEntry
        public let prefixDeletion: PrefixManager.DeletionRequest?
    }

    public private(set) var entries: [LibraryEntry] = []
    public private(set) var activities: [GameID: GameActivity] = [:]
    public private(set) var lastLaunches: [GameID: LaunchSummary] = [:]
    public private(set) var runtimeStatuses: [RuntimeManager.Status] = []
    public private(set) var settings: AppSettings
    public private(set) var problem: String?
    public let host = HostInfo.current()

    private let environment: AppEnvironment
    private let store: JSONDocumentStore
    private let prefixes: PrefixManager
    private var supervisors: [URL: LaunchSupervisor] = [:]
    private var runningSupervisors: [GameID: LaunchSupervisor] = [:]

    public init(environment: AppEnvironment) {
        self.environment = environment
        self.store = JSONDocumentStore(directory: environment.stateFolder)
        self.prefixes = PrefixManager(root: environment.prefixesFolder)
        self.settings = AppSettings.defaults(for: environment)
    }

    public func load() async {
        do {
            settings =
                try store.load(AppSettings.self, named: AppSettings.name) ?? AppSettings.defaults(for: environment)
            entries = try store.load(LibraryDocument.self, named: LibraryDocument.name)?.entries ?? []
        } catch {
            report(error)
        }
        await refreshRuntimes()
    }

    public func activity(of game: GameID) -> GameActivity {
        activities[game] ?? .idle
    }

    public func dismissProblem() {
        problem = nil
    }

    public func refreshRuntimes() async {
        let manager = RuntimeManager(detector: WineRuntimeDetector(searchFolders: settings.runtimeSearchFolders))
        runtimeStatuses = await manager.refresh()
    }

    public func setRuntimeSearchFolders(_ folders: [URL]) async {
        settings.runtimeSearchFolders = folders
        save(settings, named: AppSettings.name)
        await refreshRuntimes()
    }

    public func preferRuntime(_ installation: URL) {
        settings.preferredRuntime = installation
        save(settings, named: AppSettings.name)
    }

    @discardableResult
    public func addGame(executable: URL, displayName: String) -> LibraryEntry? {
        let entry = LibraryEntry(
            id: UserProfileBuilder.identifier(for: displayName, avoiding: Set(entries.map(\.id))),
            displayName: displayName.trimmingCharacters(in: .whitespacesAndNewlines),
            gameFolder: executable.deletingLastPathComponent(), executableName: executable.lastPathComponent,
            arguments: [])
        do {
            _ = try UserProfileBuilder.validatedProfile(for: entry, runtimeID: WineRuntime.runtimeID)
        } catch {
            report(error)
            return nil
        }
        entries.append(entry)
        saveLibrary()
        return entry
    }

    public func updateArguments(of game: GameID, to arguments: [String]) {
        guard let index = entries.firstIndex(where: { $0.id == game }) else {
            return
        }
        entries[index].arguments = arguments
        saveLibrary()
    }

    public func prepareRemoval(of game: GameID) async -> PendingRemoval? {
        guard let entry = entries.first(where: { $0.id == game }), !activity(of: game).isActive else {
            return nil
        }
        do {
            return PendingRemoval(entry: entry, prefixDeletion: try await prefixes.requestDeletion(of: game))
        } catch PrefixError.notFound {
            return PendingRemoval(entry: entry, prefixDeletion: nil)
        } catch {
            report(error)
            return nil
        }
    }

    public func confirmRemoval(_ removal: PendingRemoval, deletingPrefix: Bool) async {
        if deletingPrefix, let deletion = removal.prefixDeletion {
            do {
                try await prefixes.delete(confirming: deletion)
            } catch {
                report(error)
                return
            }
        }
        entries.removeAll { $0.id == removal.entry.id }
        activities[removal.entry.id] = nil
        lastLaunches[removal.entry.id] = nil
        saveLibrary()
    }

    public func play(_ game: GameID) {
        guard let entry = entries.first(where: { $0.id == game }), !activity(of: game).isActive else {
            return
        }
        activities[game] = .preparing
        Task {
            await run(entry)
        }
    }

    public func stop(_ game: GameID) {
        guard activity(of: game) == .running, let supervisor = runningSupervisors[game] else {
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

    private func run(_ entry: LibraryEntry) async {
        do {
            let runtime = try await healthyRuntime()
            let profile = try UserProfileBuilder.validatedProfile(for: entry, runtimeID: runtime.id)
            let supervisor = try supervisor(for: runtime)
            let request = LaunchRequest(gameID: entry.id, profile: profile, gameFolder: entry.gameFolder)
            let game = entry.id
            let start = try await supervisor.launch(request) { [weak self] phase in await self?.show(phase, for: game) }
            switch start {
            case .finished(let outcome, let logs):
                finish(entry.id, outcome: outcome, logs: logs)
            case .running(let logs):
                runningSupervisors[entry.id] = supervisor
                defer { runningSupervisors[entry.id] = nil }
                activities[entry.id] = .running
                lastLaunches[entry.id] = LaunchSummary(logs: logs, outcome: nil)
                if let outcome = await supervisor.waitForCompletion(of: entry.id) {
                    finish(entry.id, outcome: outcome, logs: logs)
                }
            }
        } catch let error as any UserFacingError {
            activities[entry.id] = .failed(message: error.userMessage, suggestions: error.suggestedActions.map(\.title))
        } catch {
            activities[entry.id] = .failed(message: "\(error)", suggestions: [])
        }
    }

    private func show(_ phase: LaunchPhase, for game: GameID) {
        switch phase {
        case .creatingEnvironment:
            activities[game] = .settingUpEnvironment
        case .updatingEnvironment:
            activities[game] = .updatingEnvironment
        case .startingGame:
            activities[game] = .preparing
        }
    }

    private func finish(_ game: GameID, outcome: LaunchOutcome, logs: URL) {
        activities[game] = .finished(outcome)
        lastLaunches[game] = LaunchSummary(logs: logs, outcome: outcome)
    }

    private func healthyRuntime() async throws -> WineRuntime {
        await refreshRuntimes()
        let isPreferred = { (status: RuntimeManager.Status) in status.installation == self.settings.preferredRuntime }
        let preferredFirst = runtimeStatuses.filter(isPreferred) + runtimeStatuses.filter { !isPreferred($0) }
        for status in preferredFirst {
            if case .healthy = status.health {
                return WineRuntime(installation: status.installation)
            }
        }
        if case .unhealthy(let error) = runtimeStatuses.first?.health {
            throw LaunchError.runtimeUnavailable(error)
        }
        throw LaunchError.runtimeUnavailable(
            .missingFiles(path: settings.runtimeSearchFolders.map(\.path).joined(separator: ", ")))
    }

    private func supervisor(for runtime: WineRuntime) throws -> LaunchSupervisor {
        if let existing = supervisors[runtime.installation] {
            return existing
        }
        let redactor = try Redactor(
            homeDirectory: environment.homeFolder, userName: environment.userName,
            environment: ProcessInfo.processInfo.environment)
        let supervisor = LaunchSupervisor(
            runtime: runtime, prefixes: prefixes, logsRoot: environment.logsFolder, redactor: redactor)
        supervisors[runtime.installation] = supervisor
        return supervisor
    }

    private func saveLibrary() {
        save(LibraryDocument(entries: entries), named: LibraryDocument.name)
    }

    private func save(_ document: some VersionedDocument, named name: String) {
        do {
            try store.save(document, named: name)
        } catch {
            report(error)
        }
    }

    private func report(_ error: any Error) {
        problem = (error as? any UserFacingError)?.userMessage ?? "\(error)"
    }
}
