import CoreModels
import Foundation
import LaunchKit
import Testing

@testable import LibraryFeature

@MainActor
struct RealSteamGameTests {
    private nonisolated static let environment = ProcessInfo.processInfo.environment
    private nonisolated static let installation = environment["RUNTIMEKIT_WINE"]
    private nonisolated static let prefixes = environment["LIBRARYFEATURE_STEAM_PREFIXES"]
    private nonisolated static let appID = environment["LAUNCHKIT_STEAM_APP_ID"].flatMap(Int.init)
    private static let wait = Duration.milliseconds(500)

    @Test(
        .enabled(
            if: installation != nil && prefixes != nil && appID != nil,
            "Set RUNTIMEKIT_WINE, LIBRARYFEATURE_STEAM_PREFIXES (holding a signed in Steam) and LAUNCHKIT_STEAM_APP_ID")
    )
    func findsPlaysAndStopsASteamGameFromTheLibrary() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "LibraryFeatureTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let environment = try Self.environment(in: root)
        let model = try await Self.modelWithSteam(environment: environment)

        await model.findSteamGames()
        let game = try #require(model.entries.first { $0.steamAppID == Self.appID })
        model.play(game.id)
        try await Self.waitWhile(model, game.id) { $0 != .running && !$0.isFailure }
        #expect(model.activity(of: game.id) == .running)
        #expect(model.activity(of: SteamClient.gameID) == .running)

        model.stop(game.id)
        try await Self.waitWhile(model, game.id) { $0.isActive }
        #expect(model.activity(of: game.id) == .closed)

        let restarted = AppModel(environment: environment)
        await restarted.load()
        try await Self.waitWhile(restarted, SteamClient.gameID) { $0 != .running }
        #expect(restarted.entries.contains { $0.steamAppID == Self.appID })

        restarted.stop(SteamClient.gameID)
        try await Self.waitWhile(restarted, SteamClient.gameID) { $0.isActive }
        try await Self.waitWhile(model, SteamClient.gameID) { $0.isActive }
        #expect(restarted.activity(of: SteamClient.gameID) == .closed)
    }

    private static func environment(in root: URL) throws -> AppEnvironment {
        let support = root.appending(path: "Support")
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(
            at: support.appending(path: "Prefixes"), withDestinationURL: URL(filePath: try #require(prefixes)))
        return AppEnvironment(supportFolder: support, homeFolder: root.appending(path: "Home"), userName: "testuser")
    }

    private static func modelWithSteam(environment: AppEnvironment) async throws -> AppModel {
        let model = AppModel(environment: environment)
        await model.load()
        let wine = URL(filePath: try #require(installation)).standardizedFileURL
        await model.setRuntimeSearchFolders([wine.deletingLastPathComponent()])
        let client = URL(filePath: try #require(prefixes)).appending(path: "steam/wine")
            .appending(path: SteamClient.clientFolderRelativePath)
        model.entries = [
            LibraryEntry(
                id: SteamClient.gameID, displayName: SteamClient.displayName, gameFolder: client,
                executableName: "steam.exe", arguments: [], graphicsBackend: SteamClient.graphicsBackend,
                programBackends: SteamClient.programBackends,
                runtimeInstallation: model.runtimeStatuses.map(\.installation).first {
                    $0.standardizedFileURL.path == wine.path
                })
        ]
        model.saveLibrary()
        return model
    }

    private static func waitWhile(
        _ model: AppModel, _ game: GameID, limit: Int = 600, _ condition: (GameActivity) -> Bool
    ) async throws {
        for _ in 0..<limit where condition(model.activity(of: game)) {
            try await Task.sleep(for: wait)
        }
    }
}

extension GameActivity {
    fileprivate var isFailure: Bool {
        if case .failed = self {
            return true
        }
        return false
    }
}
