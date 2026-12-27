import CoreModels
import Foundation

public protocol CompatibilityRuntime: Sendable {
    var id: RuntimeID { get }
    var installation: URL { get }
    var supportedGraphicsBackends: Set<GraphicsBackend> { get }
    var configurationFileNames: [String] { get }
    func healthCheck() async -> RuntimeHealth
    func makeCommand(running program: WindowsProgram, prefix: URL) -> ProcessCommand
    func initialisePrefix(at prefix: URL) async throws
    func prefixNeedsUpdate(_ prefix: URL) -> Bool
    func updatePrefix(at prefix: URL) async throws
    func terminateProcesses(in prefix: URL) async throws
    func applyLaunchSettings(_ configuration: GraphicsConfiguration, in prefix: URL) async throws
    func installedComponents(in prefix: URL) -> Set<WindowsComponentID>
    func installComponent(_ component: WindowsComponent, installers: [URL], in prefix: URL) async throws
}

public struct WindowsProgram: Sendable, Equatable {
    public let executable: URL
    public let arguments: [String]
    public let environment: [String: String]
    public let workingDirectory: URL?
    public let programArguments: [String: [String]]
    public let opensFromDesktop: Bool

    public init(
        executable: URL, arguments: [String] = [], environment: [String: String] = [:], workingDirectory: URL? = nil,
        programArguments: [String: [String]] = [:], opensFromDesktop: Bool = false
    ) {
        self.executable = executable
        self.arguments = arguments
        self.environment = environment
        self.workingDirectory = workingDirectory
        self.programArguments = programArguments
        self.opensFromDesktop = opensFromDesktop
    }
}

public enum RuntimeHealth: Sendable, Equatable {
    case healthy(RuntimeInfo)
    case unhealthy(RuntimeError)
}

public struct RuntimeInfo: Sendable, Equatable {
    public let version: String
    public let architectures: Set<RuntimeArchitecture>

    public init(version: String, architectures: Set<RuntimeArchitecture>) {
        self.version = version
        self.architectures = architectures
    }
}
