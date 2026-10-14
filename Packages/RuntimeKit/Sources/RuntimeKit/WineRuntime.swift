import CoreModels
import Foundation

public struct WineRuntime: CompatibilityRuntime {
    static let versionTimeout = Duration.seconds(30)
    static let prefixTimeout = Duration.seconds(300)
    static let disabledAddOns = "mscoree,mshtml="
    static let updateTimestampFile = ".update-timestamp"
    static let disabledUpdatesMarker = "disable"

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
        var environment = program.environment
        environment["WINEDLLOVERRIDES"] = Self.dllOverrides(adding: program.environment["WINEDLLOVERRIDES"])
        environment["WINEPREFIX"] = prefix.path
        return ProcessCommand(
            executable: wine, arguments: [program.executable.path] + program.arguments, environment: environment,
            workingDirectory: program.workingDirectory)
    }

    public func initialisePrefix(at prefix: URL) async throws {
        try await runWineboot("--init", prefix: prefix)
    }

    public func updatePrefix(at prefix: URL) async throws {
        try await runWineboot("--update", prefix: prefix)
    }

    public func prefixNeedsUpdate(_ prefix: URL) -> Bool {
        let infPath = installation.appending(path: "share/wine/wine.inf").path
        guard let modified = (try? FileManager.default.attributesOfItem(atPath: infPath))?[.modificationDate] as? Date
        else {
            return false
        }
        let timestampFile = prefix.appending(path: Self.updateTimestampFile)
        guard let recorded = try? String(contentsOf: timestampFile, encoding: .utf8) else {
            return true
        }
        if recorded.hasPrefix(Self.disabledUpdatesMarker) {
            return false
        }
        let seconds = recorded.trimmingCharacters(in: .whitespacesAndNewlines)
        return seconds != String(Int(modified.timeIntervalSince1970))
    }

    static func dllOverrides(adding programOverrides: String?) -> String {
        [disabledAddOns, programOverrides].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ";")
    }

    public var configurationFileNames: [String] {
        ["system.reg", "user.reg", "userdef.reg", Self.updateTimestampFile, WineLaunchSettings.programListFile]
    }

    public var supportedGraphicsBackends: Set<GraphicsBackend> {
        WineLaunchSettings.dxmtAvailable(in: installation)
            ? [.wined3d, .dxmt] : [.wined3d]
    }

    public func applyLaunchSettings(_ configuration: GraphicsConfiguration, in prefix: URL) async throws {
        if let unsupported = configuration.backends.subtracting(supportedGraphicsBackends).first {
            throw RuntimeError.unsupportedGraphicsBackend(unsupported)
        }
        if let unsafe = configuration.programOverrides.keys.first(where: {
            !GraphicsConfiguration.isSafeProgramName($0)
        }) {
            throw RuntimeError.unsafeProgramName(unsafe)
        }
        let setup = WineLaunchSettings(installation: installation, prefix: prefix)
        do {
            if configuration.backends.contains(.dxmt) {
                try setup.copyDXMT()
            }
            try setup.writeRegistryFile(for: configuration)
        } catch {
            throw RuntimeError.graphicsSetupFailed(reason: "\(error)")
        }
        let environment = ["WINEPREFIX": prefix.path, "WINEDLLOVERRIDES": Self.disabledAddOns]
        try await runSuccessfully(
            ProcessCommand(
                executable: wine, arguments: ["regedit", "/S", WineLaunchSettings.registryWindowsPath],
                environment: environment))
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

    private func runWineboot(_ mode: String, prefix: URL) async throws {
        let environment = ["WINEPREFIX": prefix.path, "WINEDLLOVERRIDES": Self.disabledAddOns]
        try await runSuccessfully(
            ProcessCommand(executable: wine, arguments: ["wineboot", mode], environment: environment))
        try await runSuccessfully(ProcessCommand(executable: wineserver, arguments: ["-w"], environment: environment))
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
