import Darwin
import Foundation
import RuntimeKit

public struct EpicController: Sendable {
    static let requestTimeout = Duration.seconds(60)
    public static let stopLimit = Duration.seconds(10)
    static let stopPollInterval = Duration.milliseconds(500)

    private let runtime: any CompatibilityRuntime
    private let wineprefix: URL
    private let runner: any ProcessRunner
    private let processes: WindowsProcessList

    public init(
        runtime: any CompatibilityRuntime, wineprefix: URL, runner: any ProcessRunner = FoundationProcessRunner()
    ) {
        self.runtime = runtime
        self.wineprefix = wineprefix
        self.runner = runner
        self.processes = WindowsProcessList(runner: runner)
    }

    public func stop(installFolder: URL, limit: Duration = stopLimit) async throws {
        let paths = WindowsPath.programPrefixes(in: installFolder, wineprefix: wineprefix)
        try await signal(SIGTERM, to: paths)
        let deadline = ContinuousClock.now + limit
        while try await !processes.processIDs(runningFrom: paths).isEmpty {
            guard ContinuousClock.now < deadline else {
                try await signal(SIGKILL, to: paths)
                return
            }
            try await Task.sleep(for: Self.stopPollInterval)
        }
    }

    private func signal(_ signal: Int32, to paths: [String]) async throws {
        if let errorNumber = try await processes.signal(signal, toProgramsFrom: paths) {
            throw EpicError.cannotStop(errorNumber: errorNumber)
        }
    }

    public func requestOpen(_ address: String) async throws {
        let launcher = wineprefix.appending(path: EpicGamesLauncher.setup.clientRelativePath)
        let program = WindowsProgram(
            executable: launcher, arguments: [address], workingDirectory: launcher.deletingLastPathComponent())
        let result = try await runner.run(
            runtime.makeCommand(running: program, prefix: wineprefix), timeout: Self.requestTimeout)
        guard result.exitCode == 0 else {
            throw EpicError.requestRefused(exitCode: result.exitCode)
        }
    }
}
