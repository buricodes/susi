import CoreModels
import Foundation
import LaunchKit
import ProfileKit
import RuntimeKit
import Testing

@testable import LibraryFeature

struct SteamGameEntriesTests {
    private static let common = URL(filePath: "/Prefixes/steam/wine/drive_c/Program Files (x86)/Steam/steamapps/common")
    private static let ownGame = LibraryEntry(
        id: GameID("own-game"), displayName: "Own Game", gameFolder: URL(filePath: "/Games/Own"),
        executableName: "Own.exe", arguments: [])

    private static func game(_ appID: Int, _ name: String, program: String = "Game.exe") -> SteamGame {
        SteamGame(appID: appID, name: name, installFolder: common.appending(path: name), programRelativePath: program)
    }

    private static func merged(
        _ entries: [LibraryEntry], with games: [SteamGame],
        catalogue: ProfileCatalogue = ProfileCatalogue(profiles: []),
        keeping active: Set<GameID> = []
    ) -> [LibraryEntry] {
        SteamGameEntries.merged(entries, with: games, catalogue: catalogue, keeping: active)
    }

    @Test func addsInstalledSteamGamesBesideOtherGames() throws {
        let entries = Self.merged([Self.ownGame], with: [Self.game(2_709_570, "Supermarket Together")])
        #expect(entries.first == Self.ownGame)
        let steamGame = try #require(entries.last)
        #expect(steamGame.id == GameID("supermarket-together"))
        #expect(steamGame.steamAppID == 2_709_570)
        #expect(steamGame.executableName == "Game.exe")
        #expect(steamGame.gameFolder == Self.common.appending(path: "Supermarket Together"))
    }

    @Test func keepsProgramsInSubfolders() {
        let entries = Self.merged([], with: [Self.game(10, "Deep", program: "Binaries/Win64/Deep.exe")])
        #expect(entries.first?.executableName == "Binaries/Win64/Deep.exe")
    }

    @Test func keepsTheIdentifierAndLaunchOptionsWhenAGameIsFoundAgain() {
        var first = Self.merged([], with: [Self.game(10, "Game")])
        first[0].arguments = ["-windowed"]
        let again = Self.merged(first, with: [Self.game(10, "Game Renamed")])
        #expect(again.map(\.id) == [GameID("game")])
        #expect(again.first?.arguments == ["-windowed"])
        #expect(again.first?.displayName == "Game Renamed")
    }

    @Test func remembersTheSetupsThatFailedWhenAGameIsFoundAgain() {
        var first = Self.merged([], with: [Self.game(10, "Game")])
        first[0].failedBackends = [.dxmt]
        #expect(Self.merged(first, with: [Self.game(10, "Game")]).first?.failedBackends == [.dxmt])
    }

    @Test func removesUninstalledGamesUnlessTheyAreRunning() {
        let entries = Self.merged([Self.ownGame], with: [Self.game(10, "First"), Self.game(20, "Second")])
        #expect(Self.merged(entries, with: [Self.game(20, "Second")]).map(\.steamAppID) == [nil, 20])
        #expect(Self.merged(entries, with: [], keeping: [GameID("first")]).map(\.steamAppID) == [nil, 10])
    }

    @Test func neverTakesTheSteamClientsIdentifier() {
        #expect(Self.merged([], with: [Self.game(30, "Steam")]).first?.id != SteamClient.gameID)
    }

    @Test func avoidsIdentifiersOfOtherGames() {
        let entries = Self.merged([Self.ownGame], with: [Self.game(40, "Own Game")])
        #expect(entries.map(\.id) == [GameID("own-game"), GameID("own-game-2")])
    }

    @Test func linksAnAlreadyFoundGameToANewCatalogueProfile() throws {
        let found = Self.merged([], with: [Self.game(50, "Catalogue Game")])
        let entries = Self.merged(
            found, with: [Self.game(50, "Catalogue Game")], catalogue: ProfileCatalogue(profiles: [try Self.profile()]))
        #expect(entries.first?.catalogueProfileID == ProfileID("catalogue-game"))
        #expect(entries.first?.arguments == [])
    }

    @Test func usesTheCatalogueProfileForTheSameSteamApp() throws {
        let entries = Self.merged(
            [], with: [Self.game(50, "Catalogue Game")], catalogue: ProfileCatalogue(profiles: [try Self.profile()]))
        #expect(entries.first?.catalogueProfileID == ProfileID("catalogue-game"))
        #expect(entries.first?.arguments == ["-dx11"])
    }

    private static func profile() throws -> ValidatedProfile {
        let profile: [String: Any] = [
            "schemaVersion": 1, "profileId": "catalogue-game", "profileVersion": 1, "displayName": "Catalogue Game",
            "identifiers": ["steamAppId": 50],
            "installation": ["method": "steam", "executableRelativePath": "Game.exe"],
            "runtime": ["runtimeId": "wine"], "graphics": ["backend": "dxmt"],
            "launch": ["arguments": ["-dx11"]], "compatibility": ["status": "untested"],
        ]
        return try ProfileValidator(supportedRuntimes: [RuntimeID("wine")])
            .validate(JSONSerialization.data(withJSONObject: profile))
    }

    private static let steamClient = LibraryEntry(
        id: SteamClient.gameID, displayName: "Steam", gameFolder: URL(filePath: "/Prefixes/steam/wine"),
        executableName: SteamClient.clientRelativePath, arguments: [], graphicsBackend: SteamClient.graphicsBackend,
        programBackends: SteamClient.programBackends)

    @Test func givesNewSteamGamesTheirAdvisedGraphicsAndComponents() {
        let advised = SteamGameEntries.advised(
            Self.steamClient,
            with: [
                "Old.exe": SetupAdvice(backend: .wined3d, components: [.vcrun2022]),
                "Modern.exe": SetupAdvice(backend: .dxmt, components: [.wineMono, .vcrun2022]),
            ])
        #expect(advised.programBackends?["Old.exe"] == .wined3d)
        #expect(advised.programBackends?["Modern.exe"] == nil)
        #expect(advised.components == [.wineMono, .vcrun2022])
    }

    @Test func givesSteamTheGraphicsAGamesProfileAsksFor() throws {
        let json = """
            {"schemaVersion": 1, "profileId": "launcher-game", "profileVersion": 1, "displayName": "Launcher Game",
             "identifiers": {"steamAppId": 60},
             "installation": {"method": "steam", "executableRelativePath": "Game.exe"},
             "runtime": {"runtimeId": "wine"},
             "graphics": {"backend": "wined3d", "programOverrides": {"Launcher.exe": "wined3d", "Helper.exe": "dxmt"}},
             "compatibility": {"status": "untested"}}
            """
        let profile = try ProfileValidator(supportedRuntimes: [WineRuntime.runtimeID]).validate(Data(json.utf8))
        let advised = SteamGameEntries.advised(
            Self.steamClient, with: SteamGameEntries.settings(from: profile, program: "Game.exe"))
        #expect(advised.programBackends?["Launcher.exe"] == .wined3d)
        #expect(advised.programBackends?["Game.exe"] == .wined3d)
        #expect(advised.programBackends?["Helper.exe"] == nil)
    }

    @Test func startsSteamWithD3DMetalOnlyForAGameThatUsesIt() {
        var steam = Self.steamClient
        steam.programBackends = ["b1-Win64-Shipping.exe": .d3dmetal, "Launcher.exe": .wined3d]
        let plain = SteamGameEntries.session(of: steam, d3dmetal: false)
        #expect(plain.programBackends == ["b1-Win64-Shipping.exe": .dxmt, "Launcher.exe": .wined3d])
        #expect(SteamGameEntries.session(of: steam, d3dmetal: true) == steam)
    }

    @Test func keepsD3DMetalForGamesStartedThroughALauncherWhenTheRuntimeChoosesPerProgram() {
        var steam = Self.steamClient
        steam.programBackends = ["RDR2.exe": .d3dmetal, "PlayRDR2.exe": .wined3d]
        #expect(!SteamGameEntries.wantsD3DMetal(starting: "PlayRDR2.exe", client: steam, perProgram: false))
        #expect(SteamGameEntries.wantsD3DMetal(starting: "RDR2.exe", client: steam, perProgram: false))
        #expect(SteamGameEntries.wantsD3DMetal(starting: "PlayRDR2.exe", client: steam, perProgram: true))
        steam.programBackends = ["PlayRDR2.exe": .wined3d]
        #expect(!SteamGameEntries.wantsD3DMetal(starting: "PlayRDR2.exe", client: steam, perProgram: true))
    }

    @Test func neverReplacesAChoiceAlreadyMade() {
        let advised = SteamGameEntries.advised(
            Self.steamClient, with: ["steam.exe": SetupAdvice(backend: .d3dmetal, components: [])])
        #expect(advised == Self.steamClient)
    }

    @Test func skipsProgramNamesAProfileCannotHold() {
        let advised = SteamGameEntries.advised(
            Self.steamClient, with: ["Odd&Name.exe": SetupAdvice(backend: .wined3d, components: [])])
        #expect(advised == Self.steamClient)
    }
}
