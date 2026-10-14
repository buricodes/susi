import CoreModels
import Foundation
import RuntimeKit
import Testing

@testable import LibraryFeature

@MainActor
struct RealBackupTests {
    private nonisolated static let installation = ProcessInfo.processInfo.environment["RUNTIMEKIT_WINE"]

    @Test(.enabled(if: installation != nil, "Set RUNTIMEKIT_WINE to a Wine installation folder to run"))
    func backsUpAndRestoresThroughTheAppModel() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "LibraryFeatureTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let wine = URL(filePath: try #require(Self.installation))
        let model = AppModel(
            environment: AppEnvironment(
                supportFolder: root, homeFolder: root.appending(path: "Home"), userName: "testuser"))
        await model.setRuntimeSearchFolders([wine.deletingLastPathComponent()])
        model.preferRuntime(wine)
        let game = GameID("backup-test")
        let prefix = try await model.prefixes.createPrefix(
            for: game, runtime: WineRuntime(installation: wine), runtimeVersion: "11.0")
        let userSettings = prefix.wineprefix.appending(path: "user.reg")
        let original = try Data(contentsOf: userSettings)

        await model.backUp(game)
        let backup = try #require(await model.backups(of: game).first)
        try Data("damaged".utf8).write(to: userSettings)
        await model.confirmRestore(try #require(await model.prepareRestore(of: backup, for: game)))

        #expect(try Data(contentsOf: userSettings) == original)
        #expect(model.activity(of: game) == .idle)
        #expect(model.problem == nil)
    }
}
