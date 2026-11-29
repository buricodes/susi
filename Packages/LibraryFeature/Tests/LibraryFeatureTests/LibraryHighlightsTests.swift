import CoreModels
import Foundation
import Testing

@testable import LibraryFeature

struct LibraryHighlightsTests {
    private static func entry(_ name: String, playedDaysAgo: Double? = nil) -> LibraryEntry {
        var entry = LibraryEntry(
            id: GameID(name.lowercased()), displayName: name, gameFolder: URL(filePath: "/Games/\(name)"),
            executableName: "\(name).exe", arguments: [])
        entry.goodRun = playedDaysAgo.map {
            GoodRun(backend: .dxmt, minutes: 30, endedAt: Date(timeIntervalSince1970: 1_000_000 - $0 * 86_400))
        }
        return entry
    }

    private static func names(_ entries: [LibraryEntry]) -> [String] {
        entries.map(\.displayName)
    }

    @Test func recentPutsRunningThenProblemsThenBusyThenLatestGoodRun() {
        let entries = [
            Self.entry("Old", playedDaysAgo: 9), Self.entry("New", playedDaysAgo: 1), Self.entry("Busy"),
            Self.entry("Broken"), Self.entry("Playing"),
        ]
        let kinds: [GameID: GameActivity.Kind] = [
            GameID("busy"): .busy, GameID("broken"): .bad, GameID("playing"): .running,
        ]
        let recent = LibraryHighlights.recent(entries) { kinds[$0] ?? .ready }
        #expect(Self.names(recent) == ["Playing", "Broken", "Busy", "New"])
    }

    @Test func recentLeavesOutGamesNeverPlayed() {
        let entries = [Self.entry("Unplayed"), Self.entry("Played", playedDaysAgo: 2)]
        #expect(Self.names(LibraryHighlights.recent(entries) { _ in .ready }) == ["Played"])
    }

    @Test func featuredFallsBackToTheFirstGameByName() {
        let entries = [Self.entry("Zelda"), Self.entry("alpha")]
        #expect(LibraryHighlights.featured(entries) { _ in .ready }?.displayName == "alpha")
    }

    @Test func featuredIsNilWithoutGames() {
        #expect(LibraryHighlights.featured([]) { _ in .ready } == nil)
    }
}
