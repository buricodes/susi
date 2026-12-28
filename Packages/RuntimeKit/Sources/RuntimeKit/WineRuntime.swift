import CoreModels
import Foundation

public struct WineRuntime: CompatibilityRuntime {
    static let versionTimeout = Duration.seconds(30)
    static let prefixTimeout = Duration.seconds(300)
    static let dotNetAddOn = "mscoree"
    static let browserAddOn = "mshtml"
    static let disabledAddOns = "\(dotNetAddOn),\(browserAddOn)="
    static let updateTimestampFile = ".update-timestamp"
    static let disabledUpdatesMarker = "disable"
    static let componentListFile = ".susi-components"
    static let componentRegistry = WineRegistryFile(name: "susi-components.reg")
    static let componentTimeout = Duration.seconds(600)
    static let d3dmetalSupportMarker = "share/susi/crossover"
    static let openGLRenderer = "renderer=gl"
    static let vulkanRendererMarker = "share/susi/vulkan-renderer"
    static let libraryPathFirst = "WINEDLLPATH_PREPEND"
    static let rosettaCodeRegions = "CX_APPLEGPTK_LIBD3DSHARED_PATH"

    public static let runtimeID = RuntimeID("wine")

    public let id = runtimeID
    public let installation: URL
    private let runner: any ProcessRunner
    let d3dmetal: D3DMetalLibraries?

    public init(
        installation: URL, runner: any ProcessRunner = FoundationProcessRunner(), d3dmetal: D3DMetalLibraries? = nil
    ) {
        self.installation = installation
        self.runner = runner
        self.d3dmetal = d3dmetal
    }

    public var supportsD3DMetal: Bool {
        FileManager.default.fileExists(atPath: installation.appending(path: Self.d3dmetalSupportMarker).path)
    }

    public var usesD3DMetal: Bool {
        supportsD3DMetal && d3dmetal?.isComplete == true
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
        environment["WINEDLLOVERRIDES"] = Self.dllOverrides(
            disabling: disabledAddOns(in: prefix), adding: program.environment["WINEDLLOVERRIDES"])
        environment["WINEPREFIX"] = prefix.path
        if supportsD3DMetal {
            if !keepsVulkanRenderer {
                environment["WINE_D3D_CONFIG"] = Self.openGLRenderer
            }
            environment.merge(Self.compatibilitySettings) { _, runtimeValue in runtimeValue }
        }
        environment.merge(videoEnvironment(in: prefix)) { _, video in video }
        environment.merge(d3dmetalEnvironment(in: prefix)) { _, d3dmetal in d3dmetal }
        environment.merge(Self.programArgumentsEnvironment(program.programArguments)) { _, rules in rules }
        return ProcessCommand(
            executable: wine,
            arguments: (program.opensFromDesktop ? Self.desktopOpener : []) + [program.executable.path]
                + program.arguments,
            environment: environment, workingDirectory: program.workingDirectory)
    }

    public func initialisePrefix(at prefix: URL) async throws {
        try await runWineboot("--init", prefix: prefix)
        try await runSuccessfully(
            ProcessCommand(executable: wineserver, arguments: ["-w"], environment: environment(prefix)))
        try WindowsFonts.link(in: prefix)
    }

    public func updatePrefix(at prefix: URL) async throws {
        try await runWineboot("--update", prefix: prefix)
        try await terminateProcesses(in: prefix)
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

    func disabledAddOns(in prefix: URL) -> String {
        let hasDotNet = installedComponents(in: prefix).contains { WindowsComponent.named($0).providesDotNet }
        return hasDotNet ? "\(Self.browserAddOn)=" : Self.disabledAddOns
    }

    public var configurationFileNames: [String] {
        [
            "system.reg", "user.reg", "userdef.reg", Self.updateTimestampFile, WineLaunchSettings.programListFile,
            Self.componentListFile,
        ]
    }

    public var supportedGraphicsBackends: Set<GraphicsBackend> {
        var backends: Set<GraphicsBackend> = [.wined3d]
        if WineLaunchSettings.dxmtAvailable(in: installation) {
            backends.insert(.dxmt)
        }
        if usesD3DMetal {
            backends.insert(.d3dmetal)
        }
        return backends
    }

    public func applyLaunchSettings(_ configuration: GraphicsConfiguration, in prefix: URL) async throws {
        if let unsupported = configuration.backends.subtracting(supportedGraphicsBackends).first {
            throw RuntimeError.unsupportedGraphicsBackend(unsupported)
        }
        if let unsafe = configuration.dlssPrograms.union(configuration.programOverrides.keys).first(where: {
            !GraphicsConfiguration.isSafeProgramName($0)
        }) {
            throw RuntimeError.unsafeProgramName(unsafe)
        }
        let setup = WineLaunchSettings(installation: installation, prefix: prefix)
        let marker = prefix.appending(path: WineLaunchSettings.d3dmetalMarker)
        let d3dmetalPrograms = d3dmetalPrograms(for: configuration)
        let effective =
            d3dmetalPrograms == [] && supportedGraphicsBackends.contains(.dxmt)
            ? configuration.replacing(.wined3d, with: .dxmt) : configuration
        do {
            if effective.backends.contains(.dxmt) {
                try setup.copyDXMT()
            }
            try setup.writeRegistryFile(for: effective)
            try Self.write(d3dmetalPrograms, toMarker: marker)
            try Self.write(
                effective.dlssPrograms.isEmpty ? nil : effective.dlssPrograms.sorted(),
                toMarker: prefix.appending(path: WineLaunchSettings.dlssMarker))
        } catch {
            throw RuntimeError.graphicsSetupFailed(reason: "\(error)")
        }
        try await importRegistry(WineLaunchSettings.registry, prefix: prefix)
    }

    public func installedComponents(in prefix: URL) -> Set<WindowsComponentID> {
        let list = (try? String(contentsOf: prefix.appending(path: Self.componentListFile), encoding: .utf8)) ?? ""
        return Set(list.split(separator: "\n").compactMap { WindowsComponentID(rawValue: String($0)) })
    }

    public func installComponent(_ component: WindowsComponent, installers: [URL], in prefix: URL) async throws {
        do {
            for (installer, file) in zip(component.installers, installers) {
                let result = try await runner.run(
                    ProcessCommand(
                        executable: wine, arguments: Self.installArguments(for: installer, file: file),
                        environment: environment(prefix)),
                    timeout: Self.componentTimeout)
                guard installer.successExitCodes.contains(result.exitCode) else {
                    throw RuntimeError.failed(
                        path: file.lastPathComponent, exitCode: result.exitCode, standardError: result.standardError)
                }
            }
            try await runSuccessfully(
                ProcessCommand(executable: wineserver, arguments: ["-w"], environment: environment(prefix)))
            try Self.componentRegistry.write(Self.nativeOverrides(for: component), in: prefix)
            try await importRegistry(Self.componentRegistry, prefix: prefix)
            let installed = (installedComponents(in: prefix).map(\.rawValue) + [component.id.rawValue]).sorted()
            try Data(installed.joined(separator: "\n").utf8).write(
                to: prefix.appending(path: Self.componentListFile), options: .atomic)
        } catch let error as RuntimeError {
            throw RuntimeError.componentInstallFailed(component: component.id, reason: error.technicalDetail)
        } catch {
            throw RuntimeError.componentInstallFailed(component: component.id, reason: "\(error)")
        }
    }

    static func installArguments(for installer: WindowsComponent.Installer, file: URL) -> [String] {
        switch installer.kind {
        case .program:
            [file.path] + installer.arguments
        case .windowsInstallerPackage:
            ["msiexec", "/i", hostDrivePath(of: file)] + installer.arguments
        }
    }

    public static func hostDrivePath(of file: URL) -> String {
        "Z:" + file.standardizedFileURL.path.replacingOccurrences(of: "/", with: "\\")
    }

    static func nativeOverrides(for component: WindowsComponent) -> [String] {
        [#"[HKEY_CURRENT_USER\Software\Wine\DllOverrides]"#]
            + component.nativeLibraries.map { "\"\($0)\"=\"native,builtin\"" } + [""]
    }

    private func importRegistry(_ registry: WineRegistryFile, prefix: URL) async throws {
        try await runSuccessfully(
            ProcessCommand(
                executable: wine, arguments: ["regedit", "/S", registry.windowsPath], environment: environment(prefix)))
    }

    private func environment(_ prefix: URL) -> [String: String] {
        let base = ["WINEPREFIX": prefix.path, "WINEDLLOVERRIDES": Self.disabledAddOns]
        return supportsD3DMetal ? base.merging(Self.compatibilitySettings) { _, runtimeValue in runtimeValue } : base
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
        try await runSuccessfully(
            ProcessCommand(executable: wine, arguments: ["wineboot", mode], environment: environment(prefix)))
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

extension WineRuntime {
    static func dllOverrides(disabling addOns: String, adding programOverrides: String?) -> String {
        [addOns, programOverrides].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ";")
    }

    static let compatibilitySettings = [
        "WINEMSYNC": "1", "ROSETTA_ADVERTISE_AVX": "1", "DOTNET_EnableWriteXorExecute": "0",
    ]
}
