import CoreModels
import Foundation
import LaunchKit
import Testing

@testable import LibraryFeature

struct LibraryHighlightsTests {
    private typealias Item = LibraryFeature.LibraryItem

    private static func game(_ name: String, playedDaysAgo: Double? = nil) -> Item {
        var entry = LibraryEntry(
            id: GameID(name.lowercased()), displayName: name, gameFolder: URL(filePath: "/Games/\(name)"),
            executableName: "\(name).exe", arguments: [])
        entry.goodRun = playedDaysAgo.map {
            GoodRun(backend: .dxmt, minutes: 30, endedAt: Date(timeIntervalSince1970: 1_000_000 - $0 * 86_400))
        }
        return .game(entry)
    }

    private static func epic(_ name: String, isInstalled: Bool) -> Item {
        .epic(
            EpicGame(
                appName: name, namespace: "ns", catalogItemID: "id", title: name, cover: nil, isInstalled: isInstalled))
    }

    @Test func heroPutsRunningThenProblemsThenBusyThenLatestGoodRunThenByName() {
        let items = [
            Self.game("Old", playedDaysAgo: 9), Self.game("New", playedDaysAgo: 1), Self.game("Busy"),
            Self.game("Broken"), Self.game("Playing"), Self.epic("Aardvark", isInstalled: true),
        ]
        let kinds: [GameID: GameActivity.Kind] = [
            GameID("busy"): .busy, GameID("broken"): .bad, GameID("playing"): .running,
        ]

        let hero = LibraryHighlights.hero(items) { kinds[$0] ?? .ready }

        #expect(hero.map(\.name) == ["Playing", "Broken", "Busy", "New", "Old", "Aardvark"])
    }

    @Test func heroShowsOnlyInstalledGames() {
        let items = [Self.epic("Waiting", isInstalled: false), Self.epic("Here", isInstalled: true)]

        #expect(LibraryHighlights.hero(items) { _ in .ready }.map(\.name) == ["Here"])
        #expect(LibraryHighlights.hero([]) { _ in .ready }.isEmpty)
    }

    @Test func readyToInstallLeavesOutInstalledGamesAndKeepsItsOrder() {
        let items = ["A", "B", "C"].map { Self.epic($0, isInstalled: false) } + [Self.epic("D", isInstalled: true)]

        let waiting = LibraryHighlights.readyToInstall(items)

        #expect(Set(waiting.map(\.name)) == ["A", "B", "C"])
        #expect(waiting == LibraryHighlights.readyToInstall(items.reversed()))
    }
}
