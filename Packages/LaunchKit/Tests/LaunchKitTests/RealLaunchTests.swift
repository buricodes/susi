import CoreModels
import DiagnosticsKit
import Foundation
import LaunchKit
import PrefixKit
import ProfileKit
import RuntimeKit
import Testing

struct RealLaunchTests {
    private static let installation = ProcessInfo.processInfo.environment["RUNTIMEKIT_WINE"]
    private static let fixtures = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../../TestFixtures/WindowsPrograms/build").standardizedFileURL
    private static let profile = """
        {
          "schemaVersion": 1, "profileId": "d3d11-triangle", "profileVersion": 1, "displayName": "Direct3D 11 triangle",
          "installation": {"method": "existingFolder", "executableRelativePath": "d3d11-triangle.exe"},
          "runtime": {"runtimeId": "wine"}, "graphics": {"backend": "dxmt"},
          "compatibility": {"status": "untested"}
        }
        """

    @Test(.enabled(if: installation != nil, "Set RUNTIMEKIT_WINE and run make fixtures first"))
    func launchesTheTriangleFixtureEndToEnd() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "LaunchKitTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let runtime = WineRuntime(installation: URL(filePath: try #require(Self.installation)))
        let redactor = try Redactor(
            homeDirectory: FileManager.default.homeDirectoryForCurrentUser, userName: NSUserName(), environment: [:])
        let supervisor = LaunchSupervisor(
            runtime: runtime, prefixes: PrefixManager(root: root.appending(path: "Prefixes")),
            components: VerifiedDownloader(cacheFolder: root.appending(path: "Downloads")),
            logsRoot: root.appending(path: "Logs"), redactor: redactor)
        let profile = try ProfileValidator(supportedRuntimes: [runtime.id]).validate(Data(Self.profile.utf8))
        let game = GameID("d3d11-triangle")
        let start = try await supervisor.launch(
            LaunchRequest(gameID: game, profile: profile, gameFolder: Self.fixtures))
        guard case .running = start else {
            Issue.record("Expected the triangle to still be running after startup, got \(start)")
            return
        }
        #expect(await supervisor.waitForCompletion(of: game) == .exited(code: 0))
    }
}
