import CoreModels
import DiagnosticsKit
import Foundation
import Testing

@testable import LibraryFeature

@MainActor
struct RealD3DMetalTests {
    private nonisolated static let environment = ProcessInfo.processInfo.environment
    private nonisolated static let installation = environment["LIBRARYFEATURE_CROSSOVER_WINE"]
    private nonisolated static let diskImage = environment["RUNTIMEKIT_GPTK_DMG"]
    private static let fixture = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../../TestFixtures/WindowsPrograms/build/d3d12-clear.exe").standardizedFileURL

    @Test(
        .enabled(
            if: installation != nil && diskImage != nil,
            "Set LIBRARYFEATURE_CROSSOVER_WINE (a CrossOver source runtime) and RUNTIMEKIT_GPTK_DMG"))
    func importsD3DMetalAndRunsADirect3D12GameOnIt() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "LibraryFeatureTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let model = AppModel(
            environment: AppEnvironment(
                supportFolder: root.appending(path: "Support"), homeFolder: root.appending(path: "Home"),
                userName: "testuser"))
        await model.load()
        await model.importD3DMetal(from: URL(filePath: try #require(Self.diskImage)))
        #expect(model.hasD3DMetal)
        let wine = URL(filePath: try #require(Self.installation)).standardizedFileURL
        await model.setRuntimeSearchFolders([wine.deletingLastPathComponent()])
        model.preferRuntime(
            try #require(model.runtimeStatuses.map(\.installation).first { $0.standardizedFileURL.path == wine.path }))
        let game = root.appending(path: "Game")
        try FileManager.default.createDirectory(at: game, withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: Self.fixture, to: game.appending(path: "d3d12-clear.exe"))
        let entry = try #require(
            await model.addGame(executable: game.appending(path: "d3d12-clear.exe"), displayName: "D3D12 Clear"))
        model.updateGraphics(of: entry.id, backend: .d3dmetal, programBackends: [:])

        model.play(entry.id)
        for _ in 0..<600 where !Self.isDone(model.activity(of: entry.id)) {
            try await Task.sleep(for: .milliseconds(500))
        }

        #expect(model.activity(of: entry.id) == .finished(.exited(code: 0)))
        let logs = try #require(model.lastLaunches[entry.id]?.logs)
        let output = try String(contentsOf: LaunchLogDirectory(url: logs).standardOutput, encoding: .utf8)
        #expect(output.contains("FIXTURE d3d12-clear OK, adapter: AMD Compatibility Mode"))
    }

    private static func isDone(_ activity: GameActivity) -> Bool {
        switch activity {
        case .finished, .failed: true
        default: false
        }
    }
}
