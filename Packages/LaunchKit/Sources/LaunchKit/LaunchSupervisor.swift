import CoreModels
import DiagnosticsKit
import Foundation
import PersistenceKit
import PrefixKit
import ProfileKit
import RuntimeKit

public actor LaunchSupervisor {
    private struct Session {
        let prefix: URL
        let process: any RunningProcess
        let completion: Task<LaunchOutcome, Never>
    }

    private let runtime: any CompatibilityRuntime
    private let prefixes: PrefixManager
    private let components: any ComponentSource
    private let starter: ProcessStarter
    private let startupPeriod: Duration
    private let now: @Sendable () -> Date
    private var sessions: [GameID: Session] = [:]
    private var launching: Set<GameID> = []
    private var stopRequests: Set<GameID> = []
    private var startupOutcomes: [GameID: LaunchOutcome] = [:]
    private var inStartup: Set<GameID> = []
    private static let startupPollInterval = Duration.milliseconds(50)

    public init(
        runtime: any CompatibilityRuntime, prefixes: PrefixManager, components: any ComponentSource, logsRoot: URL,
        redactor: any Redacting, launcher: any ProcessLauncher = FoundationProcessLauncher(),
        startupPeriod: Duration = .seconds(5),
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.runtime = runtime
        self.prefixes = prefixes
        self.components = components
        self.starter = ProcessStarter(logsRoot: logsRoot, redactor: redactor, launcher: launcher)
        self.startupPeriod = startupPeriod
        self.now = now
    }

    public func isRunning(_ game: GameID) -> Bool {
        sessions[game] != nil
    }

    public func launch(_ request: LaunchRequest) async throws -> LaunchStart {
        try await launch(request) { _ in }
    }

    public func launch(_ request: LaunchRequest, onPhase: @Sendable (LaunchPhase) async -> Void) async throws
        -> LaunchStart
    {
        let game = request.gameID
        guard sessions[game] == nil, !launching.contains(game) else {
            throw LaunchError.alreadyRunning(game)
        }
        launching.insert(game)
        defer { launching.remove(game) }
        let info: RuntimeInfo
        switch await runtime.healthCheck() {
        case .healthy(let healthy):
            info = healthy
        case .unhealthy(let error):
            throw LaunchError.runtimeUnavailable(error)
        }
        let program = try LaunchPreparation.program(for: request)
        let prefix = try await preparePrefix(for: game, runtimeVersion: info.version, onPhase: onPhase)
        try await installMissingComponents(request.profile.components, in: prefix.wineprefix, onPhase: onPhase)
        let graphics = request.profile.document.graphics
        try await runtime.applyLaunchSettings(
            GraphicsConfiguration(
                defaultBackend: graphics.backend, programOverrides: graphics.programOverrides ?? [:],
                dlssPrograms: request.dlssPrograms),
            in: prefix.wineprefix)
        await onPhase(.startingGame)
        let command = runtime.makeCommand(running: program, prefix: prefix.wineprefix)
        let logged = try starter.start(command, for: game, at: now())
        let record = makeRecord(request, command: command, runtimeVersion: info.version)
        let store = JSONDocumentStore(directory: logged.logs.url)
        try store.save(record, named: LaunchRecord.documentName)
        try await prefixes.recordUse(of: game, runtimeVersion: info.version)
        inStartup.insert(game)
        let completion = Task { await self.finish(game, logged: logged, record: record, store: store) }
        sessions[game] = Session(prefix: prefix.wineprefix, process: logged.process, completion: completion)
        return await startupResult(of: game, logs: logged.logs.url)
    }

    public func stop(_ game: GameID) async throws -> LaunchOutcome {
        guard let session = sessions[game] else {
            throw LaunchError.notRunning(game)
        }
        stopRequests.insert(game)
        try await runtime.terminateProcesses(in: session.prefix)
        session.process.terminate()
        return await session.completion.value
    }

    public func waitForCompletion(of game: GameID) async -> LaunchOutcome? {
        await sessions[game]?.completion.value
    }

    private func preparePrefix(for game: GameID, runtimeVersion: String, onPhase: (LaunchPhase) async -> Void)
        async throws -> Prefix
    {
        guard try await prefixes.prefix(for: game) != nil else {
            await onPhase(.creatingEnvironment)
            let prefix = try await prefixes.ensurePrefix(for: game, runtime: runtime, runtimeVersion: runtimeVersion)
            try PrivateUserFolders.apply(in: prefix.wineprefix)
            return prefix
        }
        let prefix = try await prefixes.ensurePrefix(for: game, runtime: runtime, runtimeVersion: runtimeVersion)
        if runtime.prefixNeedsUpdate(prefix.wineprefix) {
            await onPhase(.updatingEnvironment)
            try await runtime.updatePrefix(at: prefix.wineprefix)
        }
        try PrivateUserFolders.apply(in: prefix.wineprefix)
        return prefix
    }

    private func installMissingComponents(
        _ wanted: [WindowsComponentID], in prefix: URL, onPhase: (LaunchPhase) async -> Void
    ) async throws {
        let installed = runtime.installedComponents(in: prefix)
        for id in wanted where !installed.contains(id) {
            await onPhase(.installingComponent(id))
            let component = WindowsComponent.named(id)
            var files: [URL] = []
            for installer in component.installers {
                files.append(try await components.file(for: installer))
            }
            try await runtime.installComponent(component, installers: files, in: prefix)
        }
    }

    private func makeRecord(_ request: LaunchRequest, command: ProcessCommand, runtimeVersion: String) -> LaunchRecord {
        LaunchRecord(
            gameID: request.gameID, profileID: request.profile.profileID,
            profileVersion: request.profile.document.profileVersion, runtimeID: runtime.id,
            runtimeVersion: runtimeVersion,
            executable: starter.redactor.redact(command.executable.path),
            arguments: command.arguments.map(starter.redactor.redact),
            environment: command.environment.mapValues(starter.redactor.redact), startedAt: now(), endedAt: nil,
            outcome: nil)
    }

    private func startupResult(of game: GameID, logs: URL) async -> LaunchStart {
        let deadline = ContinuousClock.now + startupPeriod
        while ContinuousClock.now < deadline, startupOutcomes[game] == nil {
            try? await Task.sleep(for: Self.startupPollInterval)
        }
        inStartup.remove(game)
        guard let outcome = startupOutcomes.removeValue(forKey: game) else {
            return .running(logs: logs)
        }
        return .finished(outcome, logs: logs)
    }

    private func finish(_ game: GameID, logged: LoggedProcess, record: LaunchRecord, store: JSONDocumentStore) async
        -> LaunchOutcome
    {
        let exit = await logged.process.waitForExit()
        let outcome = LaunchOutcome(
            exit, stoppedByUser: stopRequests.remove(game) != nil,
            crashReported: LogClassifier.findings(inLogAt: logged.logs.standardError).contains { $0.category == .crash }
        )
        var finished = record
        finished.endedAt = now()
        finished.outcome = outcome
        try? store.save(finished, named: LaunchRecord.documentName)
        sessions[game] = nil
        if inStartup.contains(game) {
            startupOutcomes[game] = outcome
        }
        return outcome
    }
}
