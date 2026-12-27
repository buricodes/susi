import Foundation
import LaunchKit
import Testing

struct SteamLibraryTests {
    @Test func findsInstalledGamesWithTheirMainProgram() throws {
        let fixture = try SteamPrefixFixture()
        try fixture.addGame(appID: "2709570", name: "Supermarket Together", installdir: "Supermarket Together")
        let folder = fixture.gameFolder("Supermarket Together")
        try Data().write(to: folder.appending(path: "UnityCrashHandler64.exe"))

        let games = SteamLibrary.installedGames(in: fixture.wineprefix)

        #expect(games.map(\.appID) == [2_709_570])
        #expect(games.first?.name == "Supermarket Together")
        #expect(games.first?.installFolder.standardizedFileURL == folder.standardizedFileURL)
        #expect(games.first?.programRelativePath == "Game.exe")
    }

    @Test func findsProgramsInSubfoldersThroughLinkedFolders() throws {
        let fixture = try SteamPrefixFixture()
        try fixture.addGame(appID: "70", name: "Deep", installdir: "Deep", program: nil)
        let binaries = fixture.gameFolder("Deep").appending(path: "Binaries/Win64")
        try FileManager.default.createDirectory(at: binaries, withIntermediateDirectories: true)
        try Data().write(to: binaries.appending(path: "Deep.exe"))
        let linked = fixture.root.appending(path: "Linked")
        try FileManager.default.createSymbolicLink(at: linked, withDestinationURL: fixture.wineprefix)

        let games = SteamLibrary.installedGames(in: linked.appending(path: "", directoryHint: .isDirectory))

        #expect(games.first?.programRelativePath == "Binaries/Win64/Deep.exe")
    }

    @Test func picksUnrealsRealProgramOverItsLauncher() throws {
        let fixture = try SteamPrefixFixture()
        try fixture.addGame(appID: "80", name: "Unreal", installdir: "Unreal", program: "launcher.exe")
        let binaries = fixture.gameFolder("Unreal").appending(path: "Unreal/Binaries/Win64")
        try FileManager.default.createDirectory(at: binaries, withIntermediateDirectories: true)
        try Data().write(to: binaries.appending(path: "Unreal-Win64-Shipping.exe"))

        let games = SteamLibrary.installedGames(in: fixture.wineprefix)

        #expect(games.first?.programRelativePath == "Unreal/Binaries/Win64/Unreal-Win64-Shipping.exe")
    }

    @Test func readsEveryLibraryOnDriveC() throws {
        let fixture = try SteamPrefixFixture()
        let second = fixture.wineprefix.appending(path: "drive_c/SteamLibrary")
        try fixture.writeLibraryFolders([#"C:\Program Files (x86)\Steam"#, #"C:\SteamLibrary"#, #"D:\Games"#])
        try fixture.addGame(appID: "10", name: "First", installdir: "First")
        try fixture.addGame(appID: "20", name: "Second", installdir: "Second", library: second)

        #expect(SteamLibrary.installedGames(in: fixture.wineprefix).map(\.appID) == [10, 20])
    }

    @Test func skipsSteamsOwnToolsAndGamesWithoutAProgram() throws {
        let fixture = try SteamPrefixFixture()
        try fixture.addGame(appID: "228980", name: "Steamworks Common Redistributables", installdir: "Shared")
        try fixture.addGame(appID: "30", name: "Still downloading", installdir: "Downloading", program: nil)

        #expect(SteamLibrary.installedGames(in: fixture.wineprefix).isEmpty)
    }

    @Test(arguments: ["../../../../Escape", "Sub/Folder", "..", "", "C:\\Escape"])
    func rejectsUnsafeInstallFolders(_ installdir: String) throws {
        let fixture = try SteamPrefixFixture()
        try fixture.addGame(appID: "40", name: "Game", installdir: installdir, program: nil)
        let escaped = fixture.wineprefix.appending(path: "drive_c/Escape")
        try FileManager.default.createDirectory(at: escaped, withIntermediateDirectories: true)
        try Data().write(to: escaped.appending(path: "Game.exe"))

        #expect(SteamLibrary.installedGames(in: fixture.wineprefix).isEmpty)
    }

    @Test(arguments: ["Bad\u{07}Name", " ", ""])
    func rejectsUnsafeNames(_ name: String) throws {
        let fixture = try SteamPrefixFixture()
        try fixture.addGame(appID: "41", name: name, installdir: "Game")

        #expect(SteamLibrary.installedGames(in: fixture.wineprefix).isEmpty)
    }

    @Test func shortensVeryLongNames() throws {
        let fixture = try SteamPrefixFixture()
        try fixture.addGame(appID: "42", name: String(repeating: "a", count: 300), installdir: "Game")

        #expect(SteamLibrary.installedGames(in: fixture.wineprefix).first?.name.count == 120)
    }

    @Test(arguments: ["0", "-5", "abc", "99999999999999999999"])
    func rejectsInvalidAppIDs(_ appID: String) throws {
        let fixture = try SteamPrefixFixture()
        try fixture.addGame(appID: appID, name: "Game", installdir: "Game")

        #expect(SteamLibrary.installedGames(in: fixture.wineprefix).isEmpty)
    }

    @Test func rejectsGameFoldersThatLinkOutsideTheLibrary() throws {
        let fixture = try SteamPrefixFixture()
        try fixture.addGame(appID: "50", name: "Linked", installdir: "Linked", program: nil)
        let outside = fixture.root.appending(path: "Outside")
        try FileManager.default.createDirectory(at: outside, withIntermediateDirectories: true)
        try Data().write(to: outside.appending(path: "Game.exe"))
        try FileManager.default.createDirectory(
            at: fixture.gameFolder("Linked").deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: fixture.gameFolder("Linked"), withDestinationURL: outside)

        #expect(SteamLibrary.installedGames(in: fixture.wineprefix).isEmpty)
    }

    @Test func ignoresLibrariesThatEscapeDriveC() throws {
        let fixture = try SteamPrefixFixture()
        try fixture.writeLibraryFolders([#"C:\..\..\Outside"#, #"Z:\Users"#, #"\\server\share"#])

        #expect(SteamLibrary.installedGames(in: fixture.wineprefix).isEmpty)
    }

    @Test func ignoresOversizedManifests() throws {
        let fixture = try SteamPrefixFixture()
        try fixture.addGame(appID: "60", name: "Huge", installdir: "Huge")
        let manifest = fixture.steamapps.appending(path: "appmanifest_60.acf")
        let padding = String(repeating: " ", count: 1_048_577)
        try Data((padding + (try String(contentsOf: manifest, encoding: .utf8))).utf8).write(to: manifest)

        #expect(SteamLibrary.installedGames(in: fixture.wineprefix).isEmpty)
    }
}

struct OwnedSteamGamesTests {
    private func cache(_ fixture: SteamPrefixFixture, _ appIDs: [String]) throws {
        for appID in appIDs {
            let folder = fixture.client.appending(path: "appcache/librarycache/\(appID)")
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
    }

    private func appInfo(_ fixture: SteamPrefixFixture, _ apps: [AppInfoBuilder.App]) throws {
        try AppInfoBuilder().data(apps).write(to: fixture.client.appending(path: "appcache/appinfo.vdf"))
    }

    @Test func listsTheGamesInSteamsLibraryCache() throws {
        let fixture = try SteamPrefixFixture()
        try cache(fixture, ["1174180", "1091500", "228980", "3132990", "999", "notes"])
        try appInfo(
            fixture,
            [
                .init(appID: 1_174_180, type: "Game", name: "Red Dead Redemption 2"),
                .init(appID: 1_091_500, type: "game", name: "Cyberpunk 2077"),
                .init(appID: 228_980, type: "Game", name: "Steamworks Common Redistributables"),
                .init(appID: 3_132_990, type: "Tool", name: "Benchmark Tool"),
                .init(appID: 46_500, type: "Game", name: "Not In The Library"),
            ])

        let games = SteamLibrary.ownedGames(in: fixture.wineprefix)

        #expect(
            games == [
                OwnedSteamGame(appID: 1_091_500, name: "Cyberpunk 2077"),
                OwnedSteamGame(appID: 1_174_180, name: "Red Dead Redemption 2"),
            ])
    }

    @Test func readsSplitFilesBeforeALeftoverSingleFile() throws {
        let fixture = try SteamPrefixFixture()
        try cache(fixture, ["1174180", "1091500", "730"])
        try appInfo(fixture, [.init(appID: 730, type: "Game", name: "Left Behind")])
        let folder = fixture.client.appending(path: "appcache/appinfo")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let games = [
            AppInfoBuilder.App(appID: 1_174_180, type: "Game", name: "Red Dead Redemption 2"),
            AppInfoBuilder.App(appID: 1_091_500, type: "Game", name: "Cyberpunk 2077"),
        ]
        for (index, game) in games.enumerated() {
            try AppInfoBuilder().splitFile([game]).write(to: folder.appending(path: "appinfo_0\(index).vdf"))
        }
        try Data([1, 2, 3]).write(to: folder.appending(path: "appinfo_02.vdf"))

        #expect(SteamLibrary.ownedGames(in: fixture.wineprefix).map(\.appID) == [1_091_500, 1_174_180])
    }

    @Test func listsNothingBeforeSteamHasCachedItsLibrary() throws {
        let fixture = try SteamPrefixFixture()
        try cache(fixture, ["1174180"])

        #expect(SteamLibrary.ownedGames(in: fixture.wineprefix).isEmpty)
    }
}
