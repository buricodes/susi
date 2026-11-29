import CoreModels
import Foundation
import LaunchKit
import Testing

@testable import LibraryFeature

struct LibraryQueryTests {
    private static func entry(_ name: String, steamAppID: Int? = nil) -> LibraryEntry {
        var entry = LibraryEntry(
            id: GameID(name.lowercased()), displayName: name, gameFolder: URL(filePath: "/Games/\(name)"),
            executableName: "\(name).exe", arguments: [])
        entry.steamAppID = steamAppID
        return entry
    }

    private static let steam = LibraryEntry(
        id: SteamClient.gameID, displayName: "Steam", gameFolder: URL(filePath: "/Prefixes/steam/wine"),
        executableName: SteamClient.clientRelativePath, arguments: [])
    private static let witcher = entry("Witcher")
    private static let elden = entry("Elden", steamAppID: 1_245_620)
    private static let cyberpunk = entry("cyberpunk", steamAppID: 1_091_500)
    private static let rdr = OwnedSteamGame(appID: 1_174_180, name: "Red Dead Redemption 2")
    private static let hitman = EpicGame(
        appName: "Barbet", namespace: "3c06", catalogItemID: "92cd", title: "HITMAN", cover: nil, isInstalled: true)
    private static let entries = [witcher, steam, elden, cyberpunk]
    private static let all = LibraryItem.games(entries, notInstalled: [rdr], epic: [hitman])

    private static func kind(_ game: GameID) -> GameActivity.Kind {
        [GameID("elden"): .bad, GameID("cyberpunk"): .running][game] ?? .ready
    }

    private static func names(_ query: LibraryQuery) -> [String] {
        query.apply(to: all, kind: kind).map(\.name)
    }

    @Test func yourGamesHoldOnlyStoreGames() {
        #expect(Self.names(LibraryQuery()) == ["cyberpunk", "Elden", "HITMAN", "Red Dead Redemption 2"])
    }

    @Test func gamesAddedByHandAndLaunchersHaveTheirOwnPlaces() {
        #expect(LibraryItem.developer(Self.entries).map(\.name) == ["Witcher"])
        #expect(LibraryShelf.of(Self.steam) == .stores)
        #expect(LibraryShelf.of(Self.elden) == .games)
    }

    @Test func installedHoldsOnlyGamesReadyToPlay() {
        let notInstalled = EpicGame(
            appName: "Payday", namespace: "3b66", catalogItemID: "d916", title: "PAYDAY 2", cover: nil,
            isInstalled: false)

        let installed = LibraryItem.installed(Self.entries, epic: [Self.hitman, notInstalled])

        #expect(installed.map(\.name) == ["Elden", "cyberpunk", "HITMAN"])
    }

    @Test func sortsByStatusWithProblemsFirstThenGamesNotStartedHere() {
        #expect(
            Self.names(LibraryQuery(sort: .status)) == ["Elden", "cyberpunk", "HITMAN", "Red Dead Redemption 2"])
    }

    @Test func filtersByStore() {
        #expect(Self.names(LibraryQuery(filter: .steam)) == ["cyberpunk", "Elden", "Red Dead Redemption 2"])
        #expect(Self.names(LibraryQuery(filter: .epic)) == ["HITMAN"])
        #expect(LibraryQuery.store(of: Self.steam) == .steam)
        #expect(LibraryQuery.store(of: Self.witcher) == nil)
    }

    @Test func needsAttentionShowsOnlyGamesThatEndedBadly() {
        #expect(Self.names(LibraryQuery(filter: .needsAttention)) == ["Elden"])
    }

    @Test func searchMatchesPartOfTheNameIgnoringCaseAndSpaces() {
        #expect(Self.names(LibraryQuery(text: "  CYBER ")) == ["cyberpunk"])
        #expect(Self.names(LibraryQuery(text: "hit")) == ["HITMAN"])
        #expect(LibraryQuery(text: "x").isNarrowed)
        #expect(!LibraryQuery(text: "   ").isNarrowed)
    }

    @Test func heroLeadsWithTheGameToJumpBackIntoThenPopularGames() {
        let slides = HeroSlide.slides(featured: Self.elden, popular: PopularGames.all)

        #expect(slides.first == .game(Self.elden))
        #expect(slides.count == 1 + HeroSlide.popularLimit)
        #expect(HeroSlide.slides(featured: nil, popular: []).isEmpty)
    }
}
