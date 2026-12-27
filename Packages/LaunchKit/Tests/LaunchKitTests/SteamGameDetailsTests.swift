import Foundation
import Testing

@testable import LaunchKit

struct SteamGameDetailsTests {
    private func userConfig(_ fixture: SteamPrefixFixture, user: String = "662283014") throws -> URL {
        let config = fixture.client.appending(path: "userdata/\(user)/config")
        try FileManager.default.createDirectory(
            at: config.appending(path: "librarycache"), withIntermediateDirectories: true)
        return config
    }

    private static let localConfig = """
        "UserLocalConfigStore"
        {
            "Software" { "Valve" { "Steam" { "Apps" {
                "1174180" { "LastPlayed" "1795176018" "Playtime" "3784" }
            } } } }
        }
        """

    private static let libraryCache = #"""
        [["achievements",{"version":2,"data":{"nTotal":51,"nAchieved":16,
        "vecHighlight":[{"strID":"A31","strName":"It was THIS Big!","strDescription":"Catch a big fish.",
        "rtUnlocked":1793574521,"flAchieved":19.1,
        "strImage":"https://shared.steamstatic.com/community_assets/images/apps/1174180/a.jpg"}],
        "vecUnachieved":[{"strID":"A2","strName":"Locked","strDescription":"",
        "strImage":"https://example.com/b.jpg"}]}}],
        ["associations",{"version":2,"data":{"rgDevelopers":[{"strName":"Rockstar Studios"}],
        "rgPublishers":[{"strName":"Rockstar Games"}]}}],
        ["descriptions",{"version":1,"data":{"strFullDescription":"[h2]Outlaws[/h2] America, 1899. &quot;Run&quot;."}}]]
        """#

    @Test func readsAchievementsDetailsAndPlaytime() throws {
        let fixture = try SteamPrefixFixture()
        let config = try userConfig(fixture)
        try Data(Self.localConfig.utf8).write(to: config.appending(path: "localconfig.vdf"))
        try Data(Self.libraryCache.utf8).write(to: config.appending(path: "librarycache/1174180.json"))

        let details = try #require(SteamGameDetails.read(appID: 1_174_180, in: fixture.wineprefix))

        #expect(details.achieved == 16)
        #expect(details.achievementCount == 51)
        #expect(details.recentAchievements.map(\.name) == ["It was THIS Big!"])
        #expect(details.recentAchievements.first?.percentOfPlayers == 19.1)
        #expect(details.recentAchievements.first?.unlocked == Date(timeIntervalSince1970: 1_793_574_521))
        #expect(details.nextAchievements.first?.image == nil)
        #expect(details.developers == ["Rockstar Studios"])
        #expect(details.publishers == ["Rockstar Games"])
        #expect(details.summary == "Outlaws America, 1899. \"Run\".")
        #expect(details.playtimeMinutes == 3_784)
        #expect(details.lastPlayed == Date(timeIntervalSince1970: 1_795_176_018))
    }

    @Test func returnsNothingForAGameSteamSavedNothingAbout() throws {
        let fixture = try SteamPrefixFixture()
        let config = try userConfig(fixture)
        try Data(Self.localConfig.utf8).write(to: config.appending(path: "localconfig.vdf"))

        #expect(SteamGameDetails.read(appID: 99, in: fixture.wineprefix) == nil)
        #expect(SteamGameDetails.read(appID: 0, in: fixture.wineprefix) == nil)
    }

    @Test func shortensLongDescriptions() {
        let long = String(repeating: "word ", count: 200)

        let shortened = SteamGameDetails.plainText(long) ?? ""
        #expect(shortened.hasSuffix("…"))
        #expect(shortened.count <= SteamGameDetails.summaryLength + 1)
        #expect(SteamGameDetails.plainText("[img]x[/img]") == "x")
        #expect(SteamGameDetails.plainText("[br]") == nil)
    }
}
