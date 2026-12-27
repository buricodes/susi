import CoreModels
import Foundation
import LaunchKit
import Testing

@testable import LibraryFeature

@MainActor
struct RealSteamSetupTests {
    private nonisolated static let installation = ProcessInfo.processInfo.environment["RUNTIMEKIT_WINE"]
    private nonisolated static let allowsDownloads = ProcessInfo.processInfo.environment["RUNTIMEKIT_DOWNLOADS"] == "1"

    @Test(
        .enabled(
            if: installation != nil && allowsDownloads,
            "Set RUNTIMEKIT_WINE and RUNTIMEKIT_DOWNLOADS=1 to download Steam's installer from Valve"))
    func setsUpSteamFromValvesInstaller() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "LibraryFeatureTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let requested = URL(filePath: try #require(Self.installation)).standardizedFileURL
        let model = AppModel(
            environment: AppEnvironment(
                supportFolder: root, homeFolder: root.appending(path: "Home"), userName: "testuser"))
        await model.setRuntimeSearchFolders([requested.deletingLastPathComponent()])
        model.preferRuntime(
            try #require(
                model.runtimeStatuses.map(\.installation).first { $0.standardizedFileURL.path == requested.path }))

        model.setUpSteam()
        for _ in 0..<600 where !model.hasSteam && !Self.hasFailed(model.installProgress) {
            try await Task.sleep(for: .milliseconds(500))
        }

        let steam = try #require(model.entries.first { $0.id == SteamClient.gameID })
        #expect(steam.executableName == "steam.exe")
        #expect(steam.gameFolder.path.hasSuffix("drive_c/Program Files (x86)/Steam"))
        #expect(steam.graphicsBackend == SteamClient.graphicsBackend)
        #expect(steam.programBackends == SteamClient.programBackends)
        #expect(model.installProgress == nil)

        model.play(SteamClient.gameID)
        let webHelperLog = steam.gameFolder.appending(path: "logs/webhelper.txt")
        for _ in 0..<1_200 where !Self.webHelperStarted(webHelperLog) && model.problem == nil {
            try await Task.sleep(for: .milliseconds(500))
        }
        #expect(Self.webHelperStarted(webHelperLog))
        #expect(model.activity(of: SteamClient.gameID) == .running)
        model.stop(SteamClient.gameID)
        for _ in 0..<60 where model.activity(of: SteamClient.gameID).isActive {
            try await Task.sleep(for: .milliseconds(500))
        }
    }

    private static func webHelperStarted(_ log: URL) -> Bool {
        ((try? String(contentsOf: log, encoding: .utf8)) ?? "").contains("webhelper launched")

    }

    private static func hasFailed(_ progress: AppModel.InstallProgress?) -> Bool {
        if case .failed = progress?.stage {
            return true
        }
        return false
    }
}
