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
    private static let all = LibraryItem.all([witcher, steam, elden, cyberpunk], notInstalled: [rdr])

    private static func kind(_ game: GameID) -> GameActivity.Kind {
        [GameID("elden"): .bad, GameID("witcher"): .running][game] ?? .ready
    }

    private static func names(_ query: LibraryQuery) -> [String] {
        query.apply(to: all, kind: kind).map(\.name)
    }

    @Test func sortsByNameIgnoringCase() {
        #expect(Self.names(LibraryQuery()) == ["cyberpunk", "Elden", "Red Dead Redemption 2", "Steam", "Witcher"])
    }

    @Test func sortsByStatusWithProblemsFirstThenName() {
        #expect(
            Self.names(LibraryQuery(sort: .status)) == [
                "Elden", "Witcher", "cyberpunk", "Steam", "Red Dead Redemption 2",
            ])
    }

    @Test func countsSteamItselfAsSteam() {
        #expect(Self.names(LibraryQuery(filter: .steam)) == ["cyberpunk", "Elden", "Red Dead Redemption 2", "Steam"])
        #expect(Self.names(LibraryQuery(filter: .other)) == ["Witcher"])
    }

    @Test func needsAttentionShowsOnlyGamesThatEndedBadly() {
        #expect(Self.names(LibraryQuery(filter: .needsAttention)) == ["Elden"])
    }

    @Test func gamesNotInstalledYetAreSteamGamesWithoutProblems() {
        let item = LibraryItem.notInstalled(Self.rdr)

        #expect(LibraryQuery.matches(.steam, item, kind: Self.kind))
        #expect(!LibraryQuery.matches(.other, item, kind: Self.kind))
        #expect(!LibraryQuery.matches(.needsAttention, item, kind: Self.kind))
        #expect(item.id != LibraryItem.game(Self.cyberpunk).id)
    }

    @Test func searchMatchesPartOfTheNameIgnoringCaseAndSpaces() {
        #expect(Self.names(LibraryQuery(text: "  CYBER ")) == ["cyberpunk"])
        #expect(LibraryQuery(text: "x").isNarrowed)
        #expect(!LibraryQuery(text: "   ").isNarrowed)
    }
}
