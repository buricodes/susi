import CoreModels
import DiagnosticsKit
import Foundation
import LaunchKit
import PrefixKit
import ProfileKit
import RuntimeKit
import Testing

struct RealInstallTests {
    private static let installation = ProcessInfo.processInfo.environment["RUNTIMEKIT_WINE"]
    private static let installer = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../../TestFixtures/WindowsPrograms/build/fixture-installer.exe").standardizedFileURL
    private static let profile = """
        {
          "schemaVersion": 1, "profileId": "fixture-game", "profileVersion": 1, "displayName": "Fixture Game",
          "installation": {"method": "localInstaller", "executableRelativePath": "fixture-game.exe"},
          "runtime": {"runtimeId": "wine"}, "graphics": {"backend": "dxmt"}, "compatibility": {"status": "untested"}
        }
        """

    @Test(.enabled(if: installation != nil, "Set RUNTIMEKIT_WINE and run make fixtures first"))
    func installsAndLaunchesTheFixtureGame() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "LaunchKitTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let runtime = WineRuntime(installation: URL(filePath: try #require(Self.installation)))
        let prefixes = PrefixManager(root: root.appending(path: "Prefixes"))
        let redactor = try Redactor(homeDirectory: root, userName: "", environment: [:])
        let logs = root.appending(path: "Logs")
        let game = GameID("fixture-game")

        let installed = try await GameInstaller(
            runtime: runtime, prefixes: prefixes, logsRoot: logs, redactor: redactor
        )
        .install(Self.installer, for: game)
        let program = try #require(installed.candidates.first)
        #expect(installed.candidates.count == 1)
        #expect(program.path.hasSuffix("drive_c/Program Files/Fixture Game/fixture-game.exe"))

        let profile = try ProfileValidator(supportedRuntimes: [runtime.id]).validate(Data(Self.profile.utf8))
        let supervisor = LaunchSupervisor(
            runtime: runtime, prefixes: prefixes,
            components: VerifiedDownloader(cacheFolder: root.appending(path: "Downloads")),
            logsRoot: logs, redactor: redactor)
        let request = LaunchRequest(gameID: game, profile: profile, gameFolder: program.deletingLastPathComponent())
        guard case .finished(.exited(code: 0), let launchLogs) = try await supervisor.launch(request) else {
            Issue.record("The installed fixture did not exit cleanly")
            return
        }
        let output = try String(contentsOf: launchLogs.appending(path: "stdout.log"), encoding: .utf8)
        #expect(output.contains("FIXTURE console-hello OK"))
    }
}
