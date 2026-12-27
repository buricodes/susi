import Foundation
import LaunchKit
import Testing

struct EpicLibraryTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "EpicLibraryTests-\(UUID().uuidString)")

    private var wineprefix: URL {
        root.appending(path: "wine")
    }

    private func write(_ text: String, to relativePath: String) throws {
        let file = wineprefix.appending(path: relativePath)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: file)
    }

    private func writeCatalog(_ json: String) throws {
        try write(
            Data(json.utf8).base64EncodedString(),
            to: "drive_c/ProgramData/Epic/EpicGamesLauncher/Data/Catalog/catcache.bin")
    }

    private static func item(
        _ title: String, app: String, categories: [String] = ["games"], mainGame: String? = nil,
        platform: String = "Windows", cover: String = "https://cdn1.epicgames.com/ns/item/tall.jpg",
        description: String? = nil
    ) -> String {
        let main = mainGame.map { #","mainGameItem":{"id":"\#($0)"}"# } ?? ""
        let paths = categories.map { #"{"path":"\#($0)"}"# }.joined(separator: ",")
        return #"""
            {"id":"item\#(app)","namespace":"ns\#(app)","title":"\#(title)","categories":[\#(paths)],
            "description":"\#(description ?? title)","developer":"Studio",
            "keyImages":[{"type":"DieselGameBoxTall","url":"\#(cover)"},{"type":"DieselGameBox","url":"\#(cover)"}],
            "releaseInfo":[{"appId":"\#(app)","platform":["\#(platform)"]}]\#(main)}
            """#
    }

    @Test func listsGamesFromTheLaunchersCatalogAndMarksInstalledOnes() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        try writeCatalog(
            "["
                + [
                    Self.item("HITMAN", app: "Barbet"), Self.item("PAYDAY 2", app: "Payday"),
                    Self.item("HITMAN Upgrade", app: "Up", mainGame: "item-Barbet"),
                    Self.item("Twinmotion", app: "Twin", categories: ["software"]),
                    Self.item("Mac Only", app: "Mac", platform: "Mac"),
                    Self.item("Elsewhere", app: "Else", cover: "https://example.com/tall.jpg"),
                ].joined(separator: ",") + "]")
        try write(
            #"{"InstallationList":[{"AppName":"Barbet"}]}"#,
            to: "drive_c/ProgramData/Epic/UnrealEngineLauncher/LauncherInstalled.dat")

        let games = EpicLibrary.games(in: wineprefix)

        #expect(games.map(\.title) == ["Elsewhere", "HITMAN", "PAYDAY 2"])
        #expect(games.first { $0.appName == "Barbet" }?.isInstalled == true)
        #expect(games.first { $0.appName == "Payday" }?.isInstalled == false)
        #expect(games.first { $0.appName == "Barbet" }?.cover?.host() == "cdn1.epicgames.com")
        #expect(games.first { $0.appName == "Else" }?.cover == nil)
    }

    @Test func readsTheBannerDeveloperAndADescriptionThatSaysMoreThanTheTitle() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        try writeCatalog(
            "["
                + [
                    Self.item("PAYDAY 2", app: "Payday", description: "A co-op <i>shooter</i>."),
                    Self.item("HITMAN", app: "Barbet"),
                    Self.item("Elsewhere", app: "Else", cover: "https://example.com/wide.jpg"),
                ].joined(separator: ",") + "]")

        let games = Dictionary(uniqueKeysWithValues: EpicLibrary.games(in: wineprefix).map { ($0.appName, $0) })

        #expect(games["Payday"]?.summary == "A co-op shooter .")
        #expect(games["Payday"]?.developer == "Studio")
        #expect(games["Payday"]?.banner?.host() == "cdn1.epicgames.com")
        #expect(games["Barbet"]?.summary == nil)
        #expect(games["Else"]?.banner == nil)
    }

    @Test func countsCompleteInstallRecordsWhoseProgramExists() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        try writeCatalog(
            "[" + [Self.item("HITMAN", app: "Barbet"), Self.item("Cities", app: "Cities")].joined(separator: ",") + "]")
        let manifests = "drive_c/ProgramData/Epic/EpicGamesLauncher/Data/Manifests"
        try write(
            #"{"AppName":"Barbet","InstallLocation":"C:\\Games\\HITMAN","#
                + #""LaunchExecutable":"Retail/HITMAN.exe","bIsIncompleteInstall":false}"#,
            to: "\(manifests)/A.item")
        try write(
            #"{"AppName":"Cities","InstallLocation":"C:\\Games\\Cities","LaunchExecutable":"Cities.exe"}"#,
            to: "\(manifests)/B.item")
        try write("", to: "drive_c/Games/HITMAN/Retail/HITMAN.exe")

        let games = EpicLibrary.games(in: wineprefix)

        #expect(games.first { $0.appName == "Barbet" }?.isInstalled == true)
        #expect(games.first { $0.appName == "Barbet" }?.installFolder?.lastPathComponent == "HITMAN")
        #expect(games.first { $0.appName == "Cities" }?.isInstalled == false)
        #expect(games.first { $0.appName == "Cities" }?.installFolder == nil)
    }

    @Test func asksForSmallerArtwork() throws {
        let artwork = try #require(URL(string: "https://cdn1.epicgames.com/ns/item/wide.jpg"))

        #expect(
            EpicLibrary.resized(artwork, width: 640, height: 360).absoluteString
                == "https://cdn1.epicgames.com/ns/item/wide.jpg?w=640&h=360&resize=1")
    }

    @Test func buildsTheLaunchersAddresses() {
        let game = EpicGame(
            appName: "Barbet", namespace: "3c06", catalogItemID: "92cd", title: "HITMAN", cover: nil, isInstalled: true)

        #expect(game.launchAddress == "com.epicgames.launcher://apps/3c06%3A92cd%3ABarbet?action=launch&silent=true")
        #expect(game.installAddress == "com.epicgames.launcher://apps/3c06%3A92cd%3ABarbet?action=install")
    }

    @Test func listsNothingWithoutACatalog() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        try write("not base64 json", to: "drive_c/ProgramData/Epic/EpicGamesLauncher/Data/Catalog/catcache.bin")

        #expect(EpicLibrary.games(in: wineprefix).isEmpty)
        #expect(EpicLibrary.games(in: root.appending(path: "missing")).isEmpty)
    }

    @Test func handsTheAddressToTheLauncher() async throws {
        let runner = FakeProcessRunner()
        let address = "com.epicgames.launcher://apps/a%3Ab%3Ac?action=install"

        try await EpicController(runtime: FakeRuntime(), wineprefix: wineprefix, runner: runner).requestOpen(address)

        let request = try #require(runner.requests.first)
        #expect(request.arguments.first?.hasSuffix("EpicGamesLauncher.exe") == true)
        #expect(Array(request.arguments.dropFirst()) == [address])
    }
}
