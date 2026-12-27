import CoreModels
import DiagnosticsKit
import Foundation
import LaunchKit
import RuntimeKit
import Synchronization

final class FakeRuntime: CompatibilityRuntime {
    let id = RuntimeID("wine")
    let installation = URL(filePath: "/Fake/Wine")
    private let health: RuntimeHealth
    private let needsUpdate: Bool
    private let terminated = Mutex<[URL]>([])
    private let updated = Mutex<[URL]>([])
    private let graphics = Mutex<[GraphicsConfiguration]>([])
    private let components = Mutex<[WindowsComponentID: [URL]]>([:])
    let supportedGraphicsBackends: Set<GraphicsBackend> = [.wined3d, .dxmt]
    let configurationFileNames = ["system.reg"]

    init(
        health: RuntimeHealth = .healthy(RuntimeInfo(version: "11.0", architectures: [.intel])),
        needsUpdate: Bool = false
    ) {
        self.health = health
        self.needsUpdate = needsUpdate
    }

    var updatedPrefixes: [URL] {
        updated.withLock { $0 }
    }

    var configuredGraphics: [GraphicsConfiguration] {
        graphics.withLock { $0 }
    }

    func applyLaunchSettings(_ configuration: GraphicsConfiguration, in prefix: URL) async throws {
        graphics.withLock { $0.append(configuration) }
    }

    var terminatedPrefixes: [URL] {
        terminated.withLock { $0 }
    }

    func healthCheck() async -> RuntimeHealth {
        health
    }

    func makeCommand(running program: WindowsProgram, prefix: URL) -> ProcessCommand {
        ProcessCommand(
            executable: installation.appending(path: "bin/wine"),
            arguments: [program.executable.path] + program.arguments,
            environment: program.environment.merging(["WINEPREFIX": prefix.path]) { _, prefixValue in prefixValue },
            workingDirectory: program.workingDirectory)
    }

    func initialisePrefix(at prefix: URL) async throws {
        let commonFiles = prefix.appending(path: "drive_c/Program Files/Common Files")
        try FileManager.default.createDirectory(at: commonFiles, withIntermediateDirectories: true)
        try Data().write(to: commonFiles.appending(path: "builtin-tool.exe"))
    }

    func prefixNeedsUpdate(_ prefix: URL) -> Bool {
        needsUpdate
    }

    func updatePrefix(at prefix: URL) async throws {
        updated.withLock { $0.append(prefix) }
    }

    func terminateProcesses(in prefix: URL) async throws {
        terminated.withLock { $0.append(prefix) }
    }

    var installedComponentFiles: [WindowsComponentID: [URL]] {
        components.withLock { $0 }
    }

    func installedComponents(in prefix: URL) -> Set<WindowsComponentID> {
        Set(components.withLock { $0.keys })
    }

    func installComponent(_ component: WindowsComponent, installers: [URL], in prefix: URL) async throws {
        components.withLock { $0[component.id] = installers }
    }
}

struct FakeComponentSource: ComponentSource {
    func file(for installer: WindowsComponent.Installer) async throws -> URL {
        URL(filePath: "/Downloads").appending(path: URL(string: installer.address)?.lastPathComponent ?? "setup.exe")
    }
}

struct SecretRedactor: Redacting {
    func redact(_ text: String) -> String {
        text.replacingOccurrences(of: "SECRET", with: "[REDACTED]")
    }
}

final class FakeLauncher: ProcessLauncher {
    enum Behaviour: Sendable {
        case exits(ProcessExit)
        case runsUntilTerminated
    }

    private let behaviour: Behaviour
    private let output: String
    private let errorOutput: String
    private let onLaunch: @Sendable (ProcessCommand) -> Void
    private let launched = Mutex<[ProcessCommand]>([])

    init(
        _ behaviour: Behaviour, output: String = "", errorOutput: String = "",
        onLaunch: @escaping @Sendable (ProcessCommand) -> Void = { _ in }
    ) {
        self.behaviour = behaviour
        self.output = output
        self.errorOutput = errorOutput
        self.onLaunch = onLaunch
    }

    var commands: [ProcessCommand] {
        launched.withLock { $0 }
    }

    func launch(_ command: ProcessCommand, standardOutput: RedactedLogWriter, standardError: RedactedLogWriter) throws
        -> any RunningProcess
    {
        launched.withLock { $0.append(command) }
        onLaunch(command)
        let output = output
        let errorOutput = errorOutput
        let writing = Task {
            _ = try? await standardOutput.append(Data(output.utf8))
            _ = try? await standardError.append(Data(errorOutput.utf8))
        }
        return FakeRunningProcess(behaviour: behaviour, writing: writing)
    }
}

final class FakeRunningProcess: RunningProcess {
    private let writing: Task<Void, Never>
    private let exits: AsyncStream<ProcessExit>
    private let continuation: AsyncStream<ProcessExit>.Continuation

    init(behaviour: FakeLauncher.Behaviour, writing: Task<Void, Never>) {
        self.writing = writing
        (exits, continuation) = AsyncStream.makeStream(of: ProcessExit.self)
        if case .exits(let exit) = behaviour {
            continuation.yield(exit)
            continuation.finish()
        }
    }

    func waitForExit() async -> ProcessExit {
        await writing.value
        return await exits.first { _ in true } ?? .exited(code: -1)
    }

    func terminate() {
        continuation.yield(.killed(signal: 15))
        continuation.finish()
    }
}
