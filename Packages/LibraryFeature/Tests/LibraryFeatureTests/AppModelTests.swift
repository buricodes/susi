import CoreModels
import Foundation
import LaunchKit
import ProfileKit
import Testing

@testable import LibraryFeature

@MainActor
struct AppModelTests {
    private let root: URL
    private let environment: AppEnvironment

    init() {
        root = FileManager.default.temporaryDirectory.appending(path: "LibraryFeatureTests-\(UUID().uuidString)")
        environment = AppEnvironment(
            supportFolder: root.appending(path: "Support"), homeFolder: root.appending(path: "Home"),
            userName: "testuser")
    }

    @Test func addsGamesAndRemembersThemAfterRestart() async {
        let model = AppModel(environment: environment)
        await model.load()
        let entry = await model.addGame(
            executable: URL(filePath: "/Games/Example/Game.exe"), displayName: "Example Game")
        #expect(entry?.id == GameID("example-game"))
        #expect(entry?.gameFolder.path == "/Games/Example")

        let restarted = AppModel(environment: environment)
        await restarted.load()
        #expect(restarted.entries == model.entries)
    }

    @Test func offersAnotherSetupOnlyForFrozenOrCrashedGames() async throws {
        let model = AppModel(environment: environment)
        await model.load()
        let game = try #require(
            await model.addGame(executable: URL(filePath: "/Games/Example/Game.exe"), displayName: "Example")
        ).id
        model.activities[game] = .running
        #expect(!model.canTryAnotherSetup(game))
        model.frozenGames.insert(game)
        #expect(model.canTryAnotherSetup(game))
        model.activities[game] = .finished(.crashed(signal: 11))
        #expect(model.canTryAnotherSetup(game))
        model.activities[game] = .finished(.exited(code: 0))
        #expect(!model.canTryAnotherSetup(game))
    }

    @Test func neverOffersAnotherSetupForAStoreClient() async throws {
        let model = AppModel(environment: environment)
        await model.load()
        let launcher = try #require(
            await model.add(
                LibraryEntry(
                    id: RockstarLauncher.gameID, displayName: "Rockstar Games Launcher",
                    gameFolder: URL(filePath: "/Prefix/Launcher"), executableName: "Launcher.exe", arguments: [])))
        model.activities[launcher.id] = .running
        model.frozenGames.insert(launcher.id)
        #expect(!model.canTryAnotherSetup(launcher.id))
    }

    @Test func remembersOnlyLongRunsThatEndedCleanly() async throws {
        let model = AppModel(environment: environment)
        await model.load()
        let game = try #require(
            await model.addGame(executable: URL(filePath: "/Games/Example/Game.exe"), displayName: "Example")
        ).id
        model.activities[game] = .finished(.crashed(signal: 11))
        model.recordGoodRun(of: game, lasting: .seconds(1200))
        model.activities[game] = .finished(.stoppedByUser)
        model.recordGoodRun(of: game, lasting: .seconds(300))
        #expect(model.entries.first?.goodRun == nil)
        model.recordGoodRun(of: game, lasting: .seconds(1500))
        #expect(model.entries.first?.goodRun?.minutes == 25)
    }

    @Test func showsTheWelcomeOnceAndCanReopenIt() async {
        let model = AppModel(environment: environment)
        await model.load()
        #expect(model.isShowingWelcome)
        model.finishWelcome()
        let restarted = AppModel(environment: environment)
        await restarted.load()
        #expect(!restarted.isShowingWelcome)
        restarted.showWelcome()
        #expect(restarted.isShowingWelcome)
    }

    @Test func readsSettingsSavedBeforeTheWelcomeExisted() throws {
        let json = #"{"runtimeSearchFolders": ["file:///Wine/"]}"#
        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(json.utf8))
        #expect(!settings.hasSeenWelcome)
        #expect(!settings.hidesPopularGames)
        #expect(settings.runtimeSearchFolders == [URL(string: "file:///Wine/")])
    }

    @Test func remembersHidingPopularGames() async {
        let model = AppModel(environment: environment)
        await model.load()
        model.setShowsPopularGames(false)
        let restarted = AppModel(environment: environment)
        await restarted.load()
        #expect(restarted.settings.hidesPopularGames)
    }

    @Test func remembersWhichGamesShowThePerformanceOverlay() async {
        let model = AppModel(environment: environment)
        await model.load()
        let game = GameID("some-game")
        model.setPerformanceOverlay(true, for: game)
        let restarted = AppModel(environment: environment)
        await restarted.load()
        #expect(restarted.showsPerformanceOverlay(game))
        restarted.setPerformanceOverlay(false, for: game)
        #expect(!restarted.showsPerformanceOverlay(game))
    }

    @Test func refusesGamesWithInvalidNames() async {
        let model = AppModel(environment: environment)
        await model.load()
        #expect(
            await model.addGame(executable: URL(filePath: "/Games/Game.exe"), displayName: "Bad\u{0007}Name") == nil)
        #expect(model.entries.isEmpty)
        #expect(model.problem != nil)
    }

    @Test func remembersLaunchOptions() async {
        let model = AppModel(environment: environment)
        await model.load()
        let entry = await model.addGame(executable: URL(filePath: "/Games/Game.exe"), displayName: "Example")
        model.updateArguments(of: entry?.id ?? GameID(""), to: ["-windowed"])
        let restarted = AppModel(environment: environment)
        await restarted.load()
        #expect(restarted.entries.first?.arguments == ["-windowed"])
    }

    @Test func removesGamesWithoutAPrefix() async throws {
        let model = AppModel(environment: environment)
        await model.load()
        let entry = try #require(
            await model.addGame(executable: URL(filePath: "/Games/Game.exe"), displayName: "Example"))
        let removal = try #require(await model.prepareRemoval(of: entry.id))
        #expect(removal.prefixDeletion == nil)
        await model.confirmRemoval(removal, deletingPrefix: false)
        #expect(model.entries.isEmpty)
    }

    @Test func remembersRuntimeSearchFolders() async {
        let model = AppModel(environment: environment)
        await model.load()
        await model.setRuntimeSearchFolders([URL(filePath: "/Custom/Wine")])
        let restarted = AppModel(environment: environment)
        await restarted.load()
        #expect(restarted.settings.runtimeSearchFolders == [URL(filePath: "/Custom/Wine")])
    }

    @Test func remembersThePreferredRuntime() async {
        let model = AppModel(environment: environment)
        await model.load()
        model.preferRuntime(URL(filePath: "/Wine/own-build"))
        let restarted = AppModel(environment: environment)
        await restarted.load()
        #expect(restarted.settings.preferredRuntime == URL(filePath: "/Wine/own-build"))
    }

    @Test func remembersGraphicsSettings() async throws {
        let model = AppModel(environment: environment)
        await model.load()
        let entry = try #require(
            await model.addGame(executable: URL(filePath: "/Games/Game.exe"), displayName: "Example"))
        model.updateGraphics(of: entry.id, backend: .dxmt, programBackends: ["launcher.exe": .wined3d])
        let restarted = AppModel(environment: environment)
        await restarted.load()
        #expect(restarted.entries.first?.programBackends == ["launcher.exe": .wined3d])
    }

    @Test func refusesUnsafeProgramNamesInGraphicsSettings() async throws {
        let model = AppModel(environment: environment)
        await model.load()
        let entry = try #require(
            await model.addGame(executable: URL(filePath: "/Games/Game.exe"), displayName: "Example"))
        model.updateGraphics(of: entry.id, backend: .dxmt, programBackends: ["../evil.exe": .wined3d])
        #expect(model.entries.first?.programBackends == nil)
        #expect(model.problem != nil)
    }

    @Test func startsWithDefaultSearchFolders() async {
        let model = AppModel(environment: environment)
        await model.load()
        #expect(model.settings.runtimeSearchFolders.contains(root.appending(path: "Home/Wine")))
    }

    @Test func reportsAMissingRuntimeWhenPlaying() async throws {
        let model = AppModel(environment: environment)
        await model.load()
        let entry = try #require(
            await model.addGame(executable: URL(filePath: "/Games/Game.exe"), displayName: "Example"))
        model.play(entry.id)
        for _ in 0..<100 where model.activity(of: entry.id) == .preparing {
            try await Task.sleep(for: .milliseconds(20))
        }
        guard case .failed = model.activity(of: entry.id) else {
            Issue.record("Expected a failure, got \(model.activity(of: entry.id))")
            return
        }
    }

    @Test func reportsAFailedInstallAndClosesIt() async throws {
        let model = AppModel(environment: environment)
        await model.load()
        model.installGame(installer: URL(filePath: "/Downloads/setup.exe"), displayName: "Example")
        for _ in 0..<100 where model.installProgress?.stage == .settingUp {
            try await Task.sleep(for: .milliseconds(20))
        }
        guard case .failed = model.installProgress?.stage else {
            Issue.record("Expected a failed install, got \(String(describing: model.installProgress))")
            return
        }
        await model.cancelInstall()
        #expect(model.installProgress == nil)
        #expect(model.entries.isEmpty)
    }

    @Test func appliesAMatchingCatalogueProfile() async throws {
        let catalogueFolder = root.appending(path: "Catalogue/Profiles")
        let gameFolder = root.appending(path: "Game")
        try FileManager.default.createDirectory(at: catalogueFolder, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: gameFolder, withIntermediateDirectories: true)
        let program = gameFolder.appending(path: "Game.exe")
        try Data("game".utf8).write(to: program)
        let profile = """
            {"schemaVersion": 1, "profileId": "catalogued-game", "profileVersion": 1, "displayName": "Catalogued",
             "identifiers": {"executableSHA256": ["\(try FileFingerprint.sha256(of: program))"]},
             "installation": {"method": "existingFolder", "executableRelativePath": "Game.exe"},
             "runtime": {"runtimeId": "wine"},
             "graphics": {"backend": "dxmt", "programOverrides": {"launcher.exe": "wined3d"}},
             "launch": {"arguments": ["-video_app", "direct3d11"], "programArguments": {"Game.exe": ["-windowed"]}},
             "compatibility": {"status": "untested"}}
            """
        try Data(profile.utf8).write(to: catalogueFolder.appending(path: "catalogued-game.json"))
        let model = AppModel(
            environment: AppEnvironment(
                supportFolder: root.appending(path: "Support"), homeFolder: root.appending(path: "Home"),
                userName: "testuser", catalogueRoot: catalogueFolder.deletingLastPathComponent()))
        await model.load()
        let entry = try #require(await model.addGame(executable: program, displayName: "My Game"))
        #expect(entry.catalogueProfileID == ProfileID("catalogued-game"))
        #expect(entry.programBackends == ["launcher.exe": .wined3d])
        #expect(entry.arguments == ["-video_app", "direct3d11"])
        #expect(model.programArguments(for: entry) == ["Game.exe": ["-windowed"]])
        let store = LibraryEntry(
            id: EpicGamesLauncher.gameID, displayName: "Store", gameFolder: gameFolder, executableName: "Store.exe",
            arguments: [])
        #expect(model.programArguments(for: store) == ["Game.exe": ["-windowed"]])
        let other = LibraryEntry(
            id: GameID("other"), displayName: "Other", gameFolder: gameFolder, executableName: "Other.exe",
            arguments: [])
        #expect(model.programArguments(for: other) == [:])
    }

    @Test func remembersEachGamesRuntimeChoice() async throws {
        let model = AppModel(environment: environment)
        await model.load()
        let entry = try #require(
            await model.addGame(executable: URL(filePath: "/Games/Example/Game.exe"), displayName: "Example Game"))
        model.updateRuntime(of: entry.id, to: URL(filePath: "/Wine/other-build"))
        let restarted = AppModel(environment: environment)
        await restarted.load()
        #expect(restarted.entries.first?.runtimeInstallation == URL(filePath: "/Wine/other-build"))
    }

    @Test func keepsTheSteamIdentifierForSteam() async throws {
        let model = AppModel(environment: environment)
        await model.load()
        let entry = try #require(
            await model.addGame(executable: URL(filePath: "/Games/Steam/Game.exe"), displayName: "Steam"))
        #expect(entry.id == GameID("steam-2"))
        #expect(!model.hasSteam)
    }
}
