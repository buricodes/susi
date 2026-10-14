import CoreModels
import Foundation
import LaunchKit
import Testing

@testable import LibraryFeature

@MainActor
struct RealRuntimeChoiceTests {
    private nonisolated static let installation = ProcessInfo.processInfo.environment["RUNTIMEKIT_WINE"]

    @Test(.enabled(if: installation != nil, "Set RUNTIMEKIT_WINE to a Wine installation folder to run"))
    func usesTheGamesOwnRuntimeAndNeverFallsBack() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "LibraryFeatureTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let requested = URL(filePath: try #require(Self.installation)).standardizedFileURL
        let model = AppModel(
            environment: AppEnvironment(
                supportFolder: root, homeFolder: root.appending(path: "Home"), userName: "testuser"))
        await model.setRuntimeSearchFolders([requested.deletingLastPathComponent()])
        let wine = try #require(
            model.runtimeStatuses.map(\.installation).first { $0.standardizedFileURL.path == requested.path })
        model.preferRuntime(wine)
        let entry = try #require(
            await model.addGame(executable: root.appending(path: "Game.exe"), displayName: "Example Game"))

        #expect(try await model.healthyRuntime(for: entry.id).installation == wine)
        model.updateRuntime(of: entry.id, to: root.appending(path: "missing-wine"))
        await #expect(throws: LaunchError.self) { try await model.healthyRuntime(for: entry.id) }
        model.updateRuntime(of: entry.id, to: nil)
        #expect(try await model.healthyRuntime(for: entry.id).installation == wine)
    }
}
