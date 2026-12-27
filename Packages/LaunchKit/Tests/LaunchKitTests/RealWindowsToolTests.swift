import Foundation
import RuntimeKit
import Testing

@testable import LaunchKit

struct RealWindowsToolTests {
    private static let installation = ProcessInfo.processInfo.environment["RUNTIMEKIT_WINE"]
    private static let running: [WindowsTool: String] = [
        .taskManager: "taskmgr.exe", .wineSettings: "winecfg.exe", .uninstaller: "uninstaller.exe",
        .controllers: "joy.cpl",
    ]

    @Test(.enabled(if: installation != nil, "Set RUNTIMEKIT_WINE to a Wine installation"))
    func everyToolStaysOpenAfterTheRequestReturns() async throws {
        let prefix = FileManager.default.temporaryDirectory.appending(path: "LaunchKitTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: prefix) }
        try FileManager.default.createDirectory(at: prefix, withIntermediateDirectories: true)
        let runtime = WineRuntime(installation: URL(filePath: try #require(Self.installation)))
        try await runtime.initialisePrefix(at: prefix)

        for tool in WindowsTool.allCases {
            try await tool.open(with: runtime, wineprefix: prefix)
        }
        try await Task.sleep(for: .seconds(5))
        let processes = try await FoundationProcessRunner().run(
            ProcessCommand(executable: URL(filePath: "/bin/ps"), arguments: ["-axo", "command"]),
            timeout: .seconds(10)
        ).standardOutput.lowercased()
        try await runtime.terminateProcesses(in: prefix)

        for (tool, program) in Self.running {
            #expect(processes.contains(program), "\(tool.title) is not running")
        }
    }
}
