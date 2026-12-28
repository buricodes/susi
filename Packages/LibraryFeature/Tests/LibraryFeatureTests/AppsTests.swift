import CoreModels
import Foundation
import LaunchKit
import Testing

@testable import LibraryFeature

@MainActor
struct AppsTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "AppsTests-\(UUID().uuidString)")

    private func loadedModel() async -> AppModel {
        let model = AppModel(
            environment: AppEnvironment(
                supportFolder: root.appending(path: "Support"), homeFolder: root.appending(path: "Home"),
                userName: "testuser"))
        await model.load()
        return model
    }

    private func chromiumProgram() throws -> URL {
        let folder = root.appending(path: "Chat")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for name in ["Chat.exe", "icudtl.dat", "resources.pak"] {
            try Data().write(to: folder.appending(path: name))
        }
        return folder.appending(path: "Chat.exe")
    }

    @Test func keepsAppsApartFromGamesAfterARestart() async {
        let model = await loadedModel()
        await model.addGame(executable: URL(filePath: "/Apps/Editor.exe"), displayName: "Editor", kind: .app)
        await model.addGame(executable: URL(filePath: "/Games/Game.exe"), displayName: "Game")

        let entries = await loadedModel().entries

        #expect(LibraryItem.apps(entries).map(\.name) == ["Editor"])
        #expect(LibraryItem.developer(entries).map(\.name) == ["Game"])
        #expect(LibraryItem.games(entries, notInstalled: [], epic: []).isEmpty)
    }

    @Test func readsEntriesSavedBeforeAppsExistedAsGames() throws {
        let saved = """
            {"id": "old", "displayName": "Old", "gameFolder": "file:///Games/", "executableName": "a.exe",
             "arguments": []}
            """
        #expect(try JSONDecoder().decode(LibraryEntry.self, from: Data(saved.utf8)).kind == .game)
    }

    @Test func startsChromiumAppsWithTheOptionThatMakesThemDraw() async throws {
        let model = await loadedModel()
        let program = try chromiumProgram()
        let app = try #require(await model.addGame(executable: program, displayName: "Chat", kind: .app))
        let game = try #require(await model.addGame(executable: program, displayName: "Game"))

        #expect(await model.launchArguments(for: app) == ["--in-process-gpu"])
        #expect(await model.launchArguments(for: game).isEmpty)
        #expect(model.entries.first?.arguments.isEmpty == true)
    }

    @Test func remembersWhatIsBeingInstalled() async {
        let model = await loadedModel()
        model.installGame(installer: URL(filePath: "/Downloads/setup.msi"), displayName: "Editor", kind: .app)
        #expect(model.installProgress?.kind == .app)
    }

    @Test func opensAppsOnTheAppsPageAndGamesElsewhere() {
        let navigator = Navigator()
        navigator.open(GameID("editor"), kind: .app)
        #expect(navigator.section == .apps)
        navigator.open(GameID("game"))
        #expect(navigator.section == .library)
    }

    @Test func knowsWhichStoresPageIsOpen() {
        let navigator = Navigator()
        navigator.open(LibraryStore.epic.launcher)
        #expect(navigator.openStore == .epic)
        navigator.open(GameID("game"))
        #expect(navigator.openStore == nil)
        navigator.open(LibraryStore.steam.launcher)
        navigator.show(.library)
        #expect(navigator.openStore == nil)
    }
}
