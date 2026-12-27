import Foundation
import Testing

@testable import LibraryFeature

struct PopularGamesTests {
    @Test func leavesOutGamesTheUserAlreadyHas() {
        let owned: Set = [1_145_360, 413_150]

        let suggestions = PopularGames.suggestions(excluding: owned)

        #expect(suggestions.count == PopularGames.all.count - 2)
        #expect(suggestions.allSatisfy { !owned.contains($0.appID) })
    }

    @Test func linksToTheStorePages() throws {
        let hades = try #require(PopularGames.all.first { $0.appID == 1_145_360 })
        let balatro = try #require(PopularGames.all.first { $0.appID == 2_379_780 })

        #expect(hades.steamPage?.absoluteString == "https://store.steampowered.com/app/1145360/")
        #expect(hades.epicSearch?.absoluteString == "https://store.epicgames.com/browse?q=Hades")
        #expect(balatro.epicSearch == nil)
    }

    @Test func everyGameAppearsOnce() {
        #expect(Set(PopularGames.all.map(\.appID)).count == PopularGames.all.count)
    }
}
