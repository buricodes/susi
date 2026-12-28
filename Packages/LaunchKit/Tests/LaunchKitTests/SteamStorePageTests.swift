import Foundation
import Testing

@testable import LaunchKit

struct SteamStorePageTests {
    private static func reply(screenshots: String) -> Data {
        Data(
            #"""
            {"730":{"success":true,"data":{"short_description":"A <b>shooter</b> &amp; more",
            "genres":[{"id":"1","description":"Action"},{"id":"37","description":"Free To Play"}],
            "screenshots":[\#(screenshots)]}}}
            """#.utf8)
    }

    @Test func readsTheDescriptionGenresAndScreenshots() throws {
        let image = "https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/730/ss_1.600x338.jpg?t=1"

        let page = try #require(
            SteamStorePage.read(Self.reply(screenshots: #"{"id":0,"path_thumbnail":"\#(image)"}"#), appID: 730))

        #expect(page.summary == "A shooter & more")
        #expect(page.genres == ["Action", "Free To Play"])
        #expect(page.screenshots.map(\.thumbnail.absoluteString) == [image])
    }

    @Test(arguments: [
        ("https://shared.akamai.steamstatic.com/ss_1.1920x1080.jpg", "ss_1.1920x1080.jpg"),
        ("https://example.com/ss_1.1920x1080.jpg", "ss_1.600x338.jpg"),
    ])
    func usesTheFullPictureOnlyFromSteam(address: String, expected: String) throws {
        let thumbnail = "https://shared.akamai.steamstatic.com/ss_1.600x338.jpg"
        let reply = Self.reply(screenshots: #"{"path_thumbnail":"\#(thumbnail)","path_full":"\#(address)"}"#)

        let page = try #require(SteamStorePage.read(reply, appID: 730))

        #expect(page.screenshots.map(\.full.lastPathComponent) == [expected])
    }

    @Test(arguments: [
        "https://example.com/ss.jpg", "http://shared.steamstatic.com/ss.jpg", "file:///etc/passwd", "",
    ])
    func ignoresPicturesFromAnywhereElse(address: String) {
        let page = SteamStorePage.read(Self.reply(screenshots: #"{"path_thumbnail":"\#(address)"}"#), appID: 730)

        #expect(page?.screenshots.isEmpty == true)
    }

    @Test func readsNothingFromAnotherGameOrABrokenReply() {
        #expect(SteamStorePage.read(Self.reply(screenshots: ""), appID: 731) == nil)
        #expect(SteamStorePage.read(Data("not json".utf8), appID: 730) == nil)
        #expect(SteamStorePage.read(Data(#"{"730":{"success":false}}"#.utf8), appID: 730) == nil)
    }

    @Test func asksOnlyAboutThePublicAppID() {
        #expect(
            SteamStorePage.address(appID: 730)?.absoluteString
                == "https://store.steampowered.com/api/appdetails"
                + "?appids=730&filters=\(SteamStorePage.filters)&l=english")
        #expect(SteamStorePage.address(appID: 0) == nil)
    }
}
