import CoreModels
import DiagnosticsKit
import Foundation
import PrefixKit
import RuntimeKit

public enum InstallPhase: Sendable, Equatable {
    case creatingEnvironment
    case unpacking
    case runningInstaller
}

public actor GameInstaller {
    public struct Installation: Sendable, Equatable {
        public let prefix: Prefix
        public let candidates: [URL]
        public let logs: URL?
    }

    private struct Running {
        let prefix: URL
        let process: any RunningProcess
    }

    private let runtime: any CompatibilityRuntime
    private let prefixes: PrefixManager
    private let starter: ProcessStarter
    private let unpacker: InnoSetupUnpacker?
    private let now: @Sendable () -> Date
    private var installing: Set<GameID> = []
    private var running: [GameID: Running] = [:]
    private var cancelled: Set<GameID> = []

    public init(
        runtime: any CompatibilityRuntime, prefixes: PrefixManager, logsRoot: URL, redactor: any Redacting,
        launcher: any ProcessLauncher = FoundationProcessLauncher(), unpacker: InnoSetupUnpacker? = .installed(),
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.unpacker = unpacker
        self.runtime = runtime
        self.prefixes = prefixes
        self.starter = ProcessStarter(logsRoot: logsRoot, redactor: redactor, launcher: launcher)
        self.now = now
    }

    public func install(
        _ installer: URL, for game: GameID, arguments: [String] = [],
        onPhase: @Sendable (InstallPhase) async -> Void = { _ in }
    ) async throws -> Installation {
        guard !installing.contains(game) else {
            throw InstallError.alreadyInstalling(game)
        }
        installing.insert(game)
        defer { installing.remove(game) }
        guard FileManager.default.fileExists(atPath: installer.path) else {
            throw InstallError.installerMissing(path: installer.path)
        }
        let version = try await healthyVersion()
        await onPhase(.creatingEnvironment)
        let prefix = try await prefixes.createPrefix(for: game, runtime: runtime, runtimeVersion: version)
        do {
            try PrivateUserFolders.apply(in: prefix.wineprefix)
            if let unpacker, await unpacker.canUnpack(installer) {
                await onPhase(.unpacking)
                return try await unpack(installer, with: unpacker, for: game, in: prefix)
            }
            await onPhase(.runningInstaller)
            return try await runInstaller(installer, arguments: arguments, for: game, in: prefix)
        } catch {
            await removePrefix(of: game)
            throw error
        }
    }

    public func cancel(_ game: GameID) async throws {
        guard installing.contains(game) else {
            throw InstallError.notInstalling(game)
        }
        cancelled.insert(game)
        if let installation = running[game] {
            try await runtime.terminateProcesses(in: installation.prefix)
            installation.process.terminate()
        }
    }

    private func runInstaller(_ installer: URL, arguments: [String], for game: GameID, in prefix: Prefix)
        async throws -> Installation
    {
        if cancelled.remove(game) != nil {
            throw InstallError.cancelled
        }
        let start = now()
        let existingPrograms = InstalledProgramFinder.programs(in: prefix.wineprefix)
        let program = WindowsInstallerPackage.program(running: installer, arguments: arguments, in: prefix.wineprefix)
        let logged = try starter.start(
            runtime.makeCommand(running: program, prefix: prefix.wineprefix), for: game, at: start)
        running[game] = Running(prefix: prefix.wineprefix, process: logged.process)
        let exit = await logged.process.waitForExit()
        running[game] = nil
        if cancelled.remove(game) != nil {
            throw InstallError.cancelled
        }
        guard exit == .exited(code: 0) || WindowsInstallerPackage.succeeded(installer, with: exit) else {
            throw InstallError.installerFailed(LaunchOutcome(exit, stoppedByUser: false))
        }
        try await runtime.terminateProcesses(in: prefix.wineprefix)
        let candidates = InstalledProgramFinder.candidates(in: prefix.wineprefix, excluding: existingPrograms)
        return Installation(prefix: prefix, candidates: candidates, logs: logged.logs.url)
    }

    private func unpack(_ installer: URL, with unpacker: InnoSetupUnpacker, for game: GameID, in prefix: Prefix)
        async throws -> Installation
    {
        let existingPrograms = InstalledProgramFinder.programs(in: prefix.wineprefix)
        let destination = prefix.wineprefix.appending(path: "drive_c/Program Files/\(game.rawValue)")
        let scratch = FileManager.default.temporaryDirectory.appending(path: "innoextract-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: scratch) }
        try await unpacker.unpack(installer, into: destination, scratch: scratch)
        let candidates = InstalledProgramFinder.candidates(in: prefix.wineprefix, excluding: existingPrograms)
        return Installation(prefix: prefix, candidates: candidates, logs: nil)
    }

    private func healthyVersion() async throws -> String {
        switch await runtime.healthCheck() {
        case .healthy(let info):
            return info.version
        case .unhealthy(let error):
            throw LaunchError.runtimeUnavailable(error)
        }
    }

    private func removePrefix(of game: GameID) async {
        guard let request = try? await prefixes.requestDeletion(of: game) else {
            return
        }
        try? await prefixes.delete(confirming: request)
    }
}
