import Darwin
import Foundation
import RuntimeKit

public struct SteamController: Sendable {
    public static let pollInterval = Duration.seconds(2)
    public static let gameStartLimit = Duration.seconds(300)
    public static let shutdownLimit = Duration.seconds(30)
    public static let stopLimit = Duration.seconds(10)
    public static let readyLimit = Duration.seconds(120)
    public static let windowLimit = Duration.seconds(20)
    static let consoleLogRelativePath = "logs/console_log.txt"
    static let consoleLogMaximumBytes = 1_048_576
    static let sessionStartMarker = "Console Log Start"
    static let windowReadyMarker = "STARTUP main window"
    static let requestTimeout = Duration.seconds(60)

    private let runtime: any CompatibilityRuntime
    private let wineprefix: URL
    private let runner: any ProcessRunner
    private let processes: WindowsProcessList
    private let pollInterval: Duration

    public init(
        runtime: any CompatibilityRuntime, wineprefix: URL, runner: any ProcessRunner = FoundationProcessRunner(),
        pollInterval: Duration = Self.pollInterval
    ) {
        self.runtime = runtime
        self.wineprefix = wineprefix
        self.runner = runner
        self.processes = WindowsProcessList(runner: runner)
        self.pollInterval = pollInterval
    }

    private var client: URL {
        wineprefix.appending(path: SteamClient.clientRelativePath)
    }

    public func isClientRunning() async throws -> Bool {
        let windowsPath = WindowsPath.string(for: client, in: wineprefix).map { [$0] } ?? []
        return try await !processes.processIDs(runningFrom: [client.path] + windowsPath).isEmpty
    }

    public func isRunning(installFolder: URL) async throws -> Bool {
        try await !processIDs(in: installFolder).isEmpty
    }

    public func requestLaunch(appID: Int, arguments: [String]) async throws {
        try await requestOpen(SteamClient.launchArguments(for: appID) + arguments)
    }

    public func requestOpen(_ arguments: [String]) async throws {
        try await waitForClient()
        try await request(arguments)
    }

    public func requestOpenInWindow(_ arguments: [String], windowLimit: Duration = windowLimit) async throws {
        try await waitForClient()
        _ = try await wait(limit: windowLimit) { hasDrawnWindow }
        try await request(arguments)
    }

    private func waitForClient() async throws {
        guard try await isClientRunning() else {
            throw SteamError.clientNotRunning
        }
        guard try await wait(limit: Self.readyLimit, until: isClientReady) else {
            throw SteamError.clientDidNotStart
        }
    }

    private var hasDrawnWindow: Bool {
        let log = client.deletingLastPathComponent().appending(path: Self.consoleLogRelativePath)
        guard let text = FileTail.text(of: log, maximumBytes: Self.consoleLogMaximumBytes) else {
            return false
        }
        let session = text.range(of: Self.sessionStartMarker, options: .backwards)?.upperBound ?? text.startIndex
        return text[session...].contains(Self.windowReadyMarker)
    }

    private func isClientReady() async throws -> Bool {
        let folder =
            WindowsPath.string(for: client.deletingLastPathComponent(), in: wineprefix).map { [$0 + "\\"] } ?? []
        let hasWebHelper = try await processes.programs(runningFrom: folder).contains {
            $0.commandLine.contains(SteamClient.webHelperProgram)
        }
        guard hasWebHelper else {
            return false
        }
        return try await isClientRunning()
    }

    public func requestShutdown() async throws {
        guard try await isClientRunning() else {
            return
        }
        try await request(SteamClient.shutdownArguments)
    }

    public func waitUntilRunning(installFolder: URL, limit: Duration = gameStartLimit) async throws -> Bool {
        try await wait(limit: limit) { try await isRunning(installFolder: installFolder) }
    }

    public func waitUntilClosed(installFolder: URL) async throws {
        _ = try await wait(limit: nil) { try await !isRunning(installFolder: installFolder) }
    }

    public func waitUntilClientClosed(limit: Duration? = nil) async throws -> Bool {
        try await wait(limit: limit) { try await !isClientRunning() }
    }

    public func stop(installFolder: URL, limit: Duration = stopLimit) async throws {
        try await signal(SIGTERM, to: installFolder)
        let hasStopped = try await wait(limit: limit) { try await !isRunning(installFolder: installFolder) }
        if !hasStopped {
            try await signal(SIGKILL, to: installFolder)
        }
    }

    public func forceStopClient() async throws {
        let folder = client.deletingLastPathComponent()
        let windowsFolder = WindowsPath.string(for: folder, in: wineprefix).map { [$0 + "\\"] } ?? []
        try await signal(SIGKILL, toProcessesFrom: [folder.path + "/"] + windowsFolder)
    }

    public func terminateEverything() async throws {
        try await runtime.terminateProcesses(in: wineprefix)
    }

    private func signal(_ signal: Int32, to installFolder: URL) async throws {
        guard let folder = WindowsPath.string(for: installFolder, in: wineprefix) else {
            return
        }
        try await self.signal(signal, toProcessesFrom: [folder + "\\"])
    }

    private func signal(_ signal: Int32, toProcessesFrom paths: [String]) async throws {
        if let errorNumber = try await processes.signal(signal, toProgramsFrom: paths) {
            throw SteamError.cannotStop(errorNumber: errorNumber)
        }
    }

    private func processIDs(in installFolder: URL) async throws -> [Int32] {
        guard let folder = WindowsPath.string(for: installFolder, in: wineprefix) else {
            return []
        }
        return try await processes.processIDs(runningFrom: [folder + "\\"])
    }

    private func request(_ arguments: [String]) async throws {
        let program = WindowsProgram(
            executable: client, arguments: arguments, workingDirectory: client.deletingLastPathComponent())
        let command = runtime.makeCommand(running: program, prefix: wineprefix)
        let result = try await runner.run(command, timeout: Self.requestTimeout)
        guard result.exitCode == 0 else {
            throw SteamError.requestRefused(exitCode: result.exitCode)
        }
    }

    private func wait(limit: Duration?, until isDone: () async throws -> Bool) async throws -> Bool {
        let deadline = limit.map { ContinuousClock.now + $0 }
        while try await !isDone() {
            if let deadline, ContinuousClock.now >= deadline {
                return false
            }
            try await Task.sleep(for: pollInterval)
        }
        return true
    }
}
