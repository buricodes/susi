import CoreModels
import Foundation

public struct WineRuntime: CompatibilityRuntime {
    static let versionTimeout = Duration.seconds(30)
    static let prefixTimeout = Duration.seconds(300)
    static let prefixEnvironment = ["WINEDLLOVERRIDES": "mscoree,mshtml="]

    public static let runtimeID = RuntimeID("wine")

    public let id = runtimeID
    public let installation: URL
    private let runner: any ProcessRunner

    public init(installation: URL, runner: any ProcessRunner = FoundationProcessRunner()) {
        self.installation = installation
        self.runner = runner
    }

    var wine: URL {
        installation.appending(path: "bin/wine")
    }

    var wineserver: URL {
        installation.appending(path: "bin/wineserver")
    }

    public func healthCheck() async -> RuntimeHealth {
        do {
            return .healthy(try await inspect())
        } catch let error as RuntimeError {
            return .unhealthy(error)
        } catch {
            return .unhealthy(.cannotStart(path: wine.path, reason: "\(error)"))
        }
    }

    public func makeCommand(running program: WindowsProgram, prefix: URL) -> ProcessCommand {
        ProcessCommand(
            executable: wine,
            arguments: [program.executable.path] + program.arguments,
            environment: program.environment.merging(["WINEPREFIX": prefix.path]) { _, prefixValue in prefixValue },
            workingDirectory: program.workingDirectory)
    }

    public func initialisePrefix(at prefix: URL) async throws {
        let environment = Self.prefixEnvironment.merging(["WINEPREFIX": prefix.path]) { _, prefixValue in prefixValue }
        try await runSuccessfully(
            ProcessCommand(executable: wine, arguments: ["wineboot", "--init"], environment: environment))
        try await runSuccessfully(ProcessCommand(executable: wineserver, arguments: ["-w"], environment: environment))
    }

    public func terminateProcesses(in prefix: URL) async throws {
        let command = ProcessCommand(
            executable: wineserver, arguments: ["-k"], environment: ["WINEPREFIX": prefix.path])
        let result = try await runner.run(command, timeout: Self.versionTimeout)
        guard result.exitCode == 0 || result.standardError.isEmpty else {
            throw RuntimeError.failed(
                path: wineserver.path, exitCode: result.exitCode, standardError: result.standardError)
        }
    }

    private func inspect() async throws -> RuntimeInfo {
        for file in [wine, wineserver] where !FileManager.default.isExecutableFile(atPath: file.path) {
            throw RuntimeError.missingFiles(path: file.path)
        }
        guard try await Rosetta.isAvailable(using: runner) else {
            throw RuntimeError.rosettaMissing
        }
        let architectures: Set<RuntimeArchitecture>
        do {
            architectures = try MachOReader.architectures(of: wine)
        } catch {
            throw RuntimeError.unreadableExecutable(path: wine.path, reason: "\(error)")
        }
        return RuntimeInfo(version: try await version(), architectures: architectures)
    }

    private func version() async throws -> String {
        let result = try await runSuccessfully(
            ProcessCommand(executable: wine, arguments: ["--version"]), timeout: Self.versionTimeout)
        let line = result.standardOutput.split(whereSeparator: \.isNewline).first.map(String.init) ?? ""
        guard let match = line.prefixMatch(of: #/wine-(\d+(?:\.\d+)*)/#) else {
            throw RuntimeError.unexpectedOutput(path: wine.path, output: line)
        }
        return String(match.1)
    }

    @discardableResult
    private func runSuccessfully(_ command: ProcessCommand, timeout: Duration = prefixTimeout) async throws
        -> ProcessResult
    {
        let result = try await runner.run(command, timeout: timeout)
        if result.wasKilledBySignal && result.standardOutput.isEmpty {
            throw RuntimeError.blockedByMacOS(path: command.executable.path)
        }
        guard result.exitCode == 0 else {
            throw RuntimeError.failed(
                path: command.executable.path, exitCode: result.exitCode, standardError: result.standardError)
        }
        return result
    }
}
