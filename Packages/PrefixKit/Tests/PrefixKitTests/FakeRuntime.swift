import CoreModels
import Foundation
import RuntimeKit
import Synchronization

final class FakeRuntime: CompatibilityRuntime {
    struct InitialisationFailed: Error {}

    let id: RuntimeID
    let installation = URL(filePath: "/Fake/Wine")
    private let fails: Bool
    private let initialised = Mutex<[URL]>([])
    private let terminated = Mutex<[URL]>([])

    init(id: RuntimeID = RuntimeID("wine"), fails: Bool = false) {
        self.id = id
        self.fails = fails
    }

    var initialisedPrefixes: [URL] {
        initialised.withLock { $0 }
    }

    var terminatedPrefixes: [URL] {
        terminated.withLock { $0 }
    }

    func healthCheck() async -> RuntimeHealth {
        .healthy(RuntimeInfo(version: "11.0", architectures: [.intel]))
    }

    func makeCommand(running program: WindowsProgram, prefix: URL) -> ProcessCommand {
        ProcessCommand(executable: installation, arguments: [program.executable.path])
    }

    func prefixNeedsUpdate(_ prefix: URL) -> Bool { false }

    func updatePrefix(at prefix: URL) async throws {}

    let supportedGraphicsBackends: Set<GraphicsBackend> = [.wined3d]
    let configurationFileNames = ["system.reg", "user.reg"]

    func applyLaunchSettings(_ configuration: GraphicsConfiguration, in prefix: URL) async throws {}

    func installedComponents(in prefix: URL) -> Set<WindowsComponentID> { [] }

    func installComponent(_ component: WindowsComponent, installers: [URL], in prefix: URL) async throws {}

    func terminateProcesses(in prefix: URL) async throws {
        terminated.withLock { $0.append(prefix) }
    }

    func initialisePrefix(at prefix: URL) async throws {
        initialised.withLock { $0.append(prefix) }
        if fails {
            throw InitialisationFailed()
        }
        try Data().write(to: prefix.appending(path: "system.reg"))
    }
}
