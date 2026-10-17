import CoreModels
import Foundation
import Testing

@testable import LibraryFeature

@MainActor
struct RealHandOverTests {
    private nonisolated static let installation = ProcessInfo.processInfo.environment["RUNTIMEKIT_WINE"]
    private static let fixtures = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../../TestFixtures/WindowsPrograms/build").standardizedFileURL

    @Test(.enabled(if: installation != nil, "Set RUNTIMEKIT_WINE and run make fixtures first"))
    func followsAProgramThatStartsAnotherAndQuits() async throws {
        let wine = URL(filePath: try #require(Self.installation)).standardizedFileURL
        let root = FileManager.default.temporaryDirectory.appending(path: "LibraryFeatureTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let game = root.appending(path: "Game")
        try FileManager.default.createDirectory(at: game, withIntermediateDirectories: true)
        try FileManager.default.copyItem(
            at: wine.appending(path: "lib/wine/x86_64-windows/cmd.exe"), to: game.appending(path: "Starter.exe"))
        try FileManager.default.copyItem(
            at: Self.fixtures.appending(path: "gui-window.exe"), to: game.appending(path: "gui-window.exe"))
        let model = AppModel(
            environment: AppEnvironment(
                supportFolder: root.appending(path: "Support"), homeFolder: root.appending(path: "Home"),
                userName: "testuser"))
        await model.load()
        await model.setRuntimeSearchFolders([wine.deletingLastPathComponent()])
        model.preferRuntime(
            try #require(
                model.runtimeStatuses.map(\.installation).first {
                    $0.standardizedFileURL.path == wine.path
                }))
        let entry = try #require(
            await model.addGame(executable: game.appending(path: "Starter.exe"), displayName: "Hand Over"))
        let program = "Z:" + game.appending(path: "gui-window.exe").path.replacingOccurrences(of: "/", with: "\\")
        model.updateArguments(of: entry.id, to: ["/c", "start", "\"\"", program])
        model.updateGraphics(of: entry.id, backend: .wined3d, programBackends: [:])

        model.play(entry.id)
        var sawHandOver = false
        for _ in 0..<600 where !Self.isDone(model.activity(of: entry.id)) {
            sawHandOver = sawHandOver || model.handedOverGames.contains(entry.id)
            try await Task.sleep(for: .milliseconds(250))
        }
        #expect(sawHandOver)
        #expect(model.activity(of: entry.id) == .finished(.exited(code: 0)))
    }

    private static func isDone(_ activity: GameActivity) -> Bool {
        switch activity {
        case .finished, .failed: true
        default: false
        }
    }
}
