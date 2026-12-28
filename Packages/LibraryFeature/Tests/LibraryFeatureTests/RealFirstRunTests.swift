import CoreModels
import Foundation
import LaunchKit
import Testing

@testable import LibraryFeature

@MainActor
struct RealFirstRunTests {
    private nonisolated static let allowsDownloads = ProcessInfo.processInfo.environment["RUNTIMEKIT_DOWNLOADS"] == "1"
    private static let repository = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../..").standardizedFileURL
    private static let poll = Duration.milliseconds(500)
    private static let settleTime = Duration.seconds(30)
    private static let slowDownloadLimit = 3_600

    @Test(
        .enabled(if: allowsDownloads, "Set RUNTIMEKIT_DOWNLOADS=1 to download the published runtime and store clients"),
        arguments: [SteamClient.setup, EpicGamesLauncher.setup])
    func downloadsWineThenSetsUpAndOpensAStore(_ client: ClientSetup) async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "RealFirstRunTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let model = AppModel(
            environment: AppEnvironment(
                supportFolder: root.appending(path: "Support"), homeFolder: root.appending(path: "Home"),
                userName: "testuser", catalogueRoot: Self.repository))
        await model.load()
        #expect(model.needsRuntime)

        model.downloadRuntime(try #require(model.runtimeReleases.first))
        try await Self.wait { model.isInstallingRuntime || (model.runtimeInstall == nil && model.needsRuntime) }
        try #require(!model.needsRuntime, "\(String(describing: model.runtimeInstall?.stage))")

        if client.gameID == SteamClient.gameID {
            model.setUpSteam()
        } else {
            model.setUpEpicGamesLauncher()
        }
        try await Self.wait { model.installProgress != nil && !Self.hasFailed(model.installProgress) }
        try #require(model.installProgress == nil, "\(String(describing: model.installProgress?.stage))")
        #expect(model.entries.contains { $0.id == client.gameID })

        model.play(client.gameID)
        try await Self.wait { model.activity(of: client.gameID) != .running && model.problem == nil }
        if client.gameID == SteamClient.gameID {
            let folder = try #require(model.entries.first { $0.id == client.gameID }).gameFolder
            try await Self.wait(limit: Self.slowDownloadLimit) {
                !Self.showsSignInPage(in: folder) && model.problem == nil
            }
            #expect(Self.showsSignInPage(in: folder))
        }
        try await Task.sleep(for: Self.settleTime)
        #expect(model.activity(of: client.gameID) == .running)
        #expect(model.problem == nil)
        model.stop(client.gameID)
        try await Self.wait { model.activity(of: client.gameID).isActive }
    }

    private static func wait(limit: Int = 1_200, while condition: () -> Bool) async throws {
        for _ in 0..<limit where condition() {
            try await Task.sleep(for: poll)
        }
    }

    private static func showsSignInPage(in steamFolder: URL) -> Bool {
        let log = steamFolder.appending(path: "logs/webhelper.txt")
        return ((try? String(contentsOf: log, encoding: .utf8)) ?? "").contains("'Sign in to'")
    }

    private static func hasFailed(_ progress: AppModel.InstallProgress?) -> Bool {
        if case .failed = progress?.stage {
            return true
        }
        return false
    }
}
