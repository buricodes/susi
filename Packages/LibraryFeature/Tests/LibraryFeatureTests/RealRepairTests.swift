import CoreModels
import Foundation
import RuntimeKit
import Testing

@testable import LibraryFeature

@MainActor
struct RealRepairTests {
    private nonisolated static let installation = ProcessInfo.processInfo.environment["RUNTIMEKIT_WINE"]

    @Test(.enabled(if: installation != nil, "Set RUNTIMEKIT_WINE to a Wine installation folder to run"))
    func repairsAWindowsEnvironmentWithoutDeletingAnything() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "LibraryFeatureTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let wine = URL(filePath: try #require(Self.installation))
        let model = AppModel(
            environment: AppEnvironment(
                supportFolder: root, homeFolder: root.appending(path: "Home"), userName: "testuser"))
        await model.setRuntimeSearchFolders([wine.deletingLastPathComponent()])
        model.preferRuntime(wine)
        let game = GameID("repair-test")
        let prefix = try await model.prefixes.createPrefix(
            for: game, runtime: WineRuntime(installation: wine), runtimeVersion: "11.0")
        let users = prefix.wineprefix.appending(path: "drive_c/users")
        let account = try #require(
            try FileManager.default.contentsOfDirectory(atPath: users.path).first { $0 != "Public" })
        let documents = users.appending(path: account).appending(path: "Documents")
        let macFolder = root.appending(path: "MacDocuments")
        try FileManager.default.createDirectory(at: macFolder, withIntermediateDirectories: true)
        try? FileManager.default.removeItem(at: documents)
        try FileManager.default.createSymbolicLink(at: documents, withDestinationURL: macFolder)
        let save = prefix.wineprefix.appending(path: "drive_c/users/\(account)/AppData/Roaming/save.dat")
        try FileManager.default.createDirectory(at: save.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("progress".utf8).write(to: save)

        await model.repairEnvironment(of: game)

        #expect(model.problem == nil)
        #expect(model.activity(of: game) == .idle)
        #expect((try? FileManager.default.destinationOfSymbolicLink(atPath: documents.path)) == nil)
        #expect(try String(contentsOf: save, encoding: .utf8) == "progress")
        #expect(FileManager.default.fileExists(atPath: macFolder.path))
    }
}
