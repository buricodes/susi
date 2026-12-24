import CoreModels
import Foundation
import LaunchKit
import RuntimeKit
import Testing

@testable import LibraryFeature

@MainActor
struct DLSSTests {
    private let root = FileManager.default.temporaryDirectory.appending(
        path: "LibraryFeatureTests-\(UUID().uuidString)")

    private func write(_ paths: [String], in folder: URL) throws {
        for path in paths {
            let file = folder.appending(path: path)
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: file)
        }
    }

    private func makeModel(importing libraries: [String]) async throws -> AppModel {
        let environment = AppEnvironment(
            supportFolder: root.appending(path: "Support"), homeFolder: root.appending(path: "Home"),
            userName: "testuser")
        try write(libraries, in: environment.d3dmetalFolder)
        let model = AppModel(environment: environment)
        await model.load()
        return model
    }

    private static let direct3D =
        ["d3d10", "d3d11", "d3d12", "dxgi"].flatMap { ["wine/x86_64-windows/\($0).dll", "wine/x86_64-unix/\($0).so"] }
        + ["external/libd3dshared.dylib", "external/D3DMetal.framework"]
    private static let dlss = ["nvapi64", "nvngx"].flatMap {
        ["dlss/x86_64-windows/\($0).dll", "dlss/x86_64-unix/\($0).so"]
    }

    private func addSteamGame(to model: AppModel) throws -> LibraryEntry {
        let folder = root.appending(path: "Game")
        try write(["Play.exe", "GAME.exe", "Game's Editor.exe", "nvngx_dlss.dll"], in: folder)
        var steam = LibraryEntry(
            id: SteamClient.gameID, displayName: "Steam", gameFolder: root, executableName: "steam.exe", arguments: [])
        steam.graphicsBackend = .d3dmetal
        steam.programBackends = ["Game.exe": .d3dmetal, "Helper.exe": .d3dmetal, "Play.exe": .wined3d]
        let game = LibraryEntry(
            id: GameID("game"), displayName: "Game", gameFolder: folder, executableName: "Play.exe", arguments: [],
            steamAppID: 1)
        model.entries = [steam, game]
        return game
    }

    @Test func givesDLSSOnlyToTheGamesOwnD3DMetalPrograms() async throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let model = try await makeModel(importing: Self.direct3D + Self.dlss)
        let game = try addSteamGame(to: model)
        let steam = try #require(model.entries.first)
        #expect(await model.dlssPrograms(startedBy: steam).isEmpty)
        model.setDLSS(true, for: game.id)
        #expect(await model.dlssPrograms(startedBy: steam) == ["GAME.exe"])
        #expect(await model.dlssPrograms(startedBy: SteamGameEntries.session(of: steam, d3dmetal: false)).isEmpty)
        model.setDLSS(false, for: game.id)
        #expect(await model.dlssPrograms(startedBy: steam).isEmpty)
    }

    @Test func asksForANewImportWhenTheDLSSFilesAreMissing() async throws {
        defer { try? FileManager.default.removeItem(at: root) }
        guard ProcessInfo.processInfo.isOperatingSystemAtLeast(AppModel.dlssMinimumSystem) else {
            return
        }
        let model = try await makeModel(importing: Self.direct3D)
        let game = try addSteamGame(to: model)
        #expect(await model.dlssAvailability(for: game) == .needsNewImport)
        try write(Self.dlss, in: model.environment.d3dmetalFolder)
        #expect(await model.dlssAvailability(for: game) == .available)
        #expect(await model.dlssAvailability(for: try #require(model.entries.first)) == .unavailable)
        try FileManager.default.removeItem(at: game.gameFolder.appending(path: "nvngx_dlss.dll"))
        #expect(await model.dlssAvailability(for: game) == .unavailable)
    }
}
