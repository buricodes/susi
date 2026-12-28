import CoreModels
import DiagnosticsKit
import Foundation
import Testing

@testable import LibraryFeature

@MainActor
struct RealD3DMetalTests {
    private nonisolated static let environment = ProcessInfo.processInfo.environment
    private nonisolated static let installation = environment["LIBRARYFEATURE_D3DMETAL_WINE"]
    private nonisolated static let diskImage = environment["RUNTIMEKIT_GPTK_DMG"]
    private static let fixtures = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../../TestFixtures/WindowsPrograms/build").standardizedFileURL

    private nonisolated static let isSetUp = installation != nil && diskImage != nil
    private nonisolated static let setUpNote: Comment =
        "Set LIBRARYFEATURE_D3DMETAL_WINE (a runtime that supports D3DMetal) and RUNTIMEKIT_GPTK_DMG"

    @Test(.enabled(if: isSetUp, setUpNote))
    func importsD3DMetalAndRunsADirect3D12GameOnIt() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "LibraryFeatureTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let (model, game) = try await Self.makeModel(in: root, with: "d3d12-clear.exe")
        let output = try await Self.play(game, in: model)
        #expect(output.contains("FIXTURE d3d12-clear OK, adapter: AMD Compatibility Mode"))
    }

    @Test(.enabled(if: isSetUp, setUpNote))
    func givesAGameDLSSOnlyWhileItIsAllowed() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "LibraryFeatureTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let (model, game) = try await Self.makeModel(in: root, with: "dlss-check.exe")
        try Data().write(to: root.appending(path: "Game/nvngx_dlss.dll"))
        model.setDLSS(true, for: game)
        #expect(try await Self.play(game, in: model).contains("nvapi64 loaded\r\nnvngx loaded"))
        model.setDLSS(false, for: game)
        #expect(try await Self.play(game, in: model).contains("nvapi64 missing\r\nnvngx missing"))
    }

    private static func makeModel(in root: URL, with program: String) async throws -> (AppModel, GameID) {
        let model = AppModel(
            environment: AppEnvironment(
                supportFolder: root.appending(path: "Support"), homeFolder: root.appending(path: "Home"),
                userName: "testuser"))
        await model.load()
        await model.importD3DMetal(from: URL(filePath: try #require(diskImage)))
        #expect(model.hasD3DMetal)
        let wine = URL(filePath: try #require(installation)).standardizedFileURL
        await model.setRuntimeSearchFolders([wine.deletingLastPathComponent()])
        model.preferRuntime(
            try #require(model.runtimeStatuses.map(\.installation).first { $0.standardizedFileURL.path == wine.path }))
        let game = root.appending(path: "Game")
        try FileManager.default.createDirectory(at: game, withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: fixtures.appending(path: program), to: game.appending(path: program))
        let entry = try #require(await model.addGame(executable: game.appending(path: program), displayName: "Fixture"))
        model.updateGraphics(of: entry.id, backend: .d3dmetal, programBackends: [:])
        return (model, entry.id)
    }

    private static func play(_ game: GameID, in model: AppModel) async throws -> String {
        model.play(game)
        for _ in 0..<600 where !isDone(model.activity(of: game)) {
            try await Task.sleep(for: .milliseconds(500))
        }
        #expect(model.activity(of: game) == .finished(.exited(code: 0)))
        let logs = try #require(model.lastLaunches[game]?.logs)
        return try String(contentsOf: LaunchLogDirectory(url: logs).standardOutput, encoding: .utf8)
    }

    private static func isDone(_ activity: GameActivity) -> Bool {
        switch activity {
        case .finished, .failed: true
        default: false
        }
    }
}
