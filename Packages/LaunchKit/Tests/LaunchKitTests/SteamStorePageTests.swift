import Foundation
import LaunchKit
import Testing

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
        #expect(page.screenshots.map(\.absoluteString) == [image])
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
                + "?appids=730&filters=basic,genres,screenshots&l=english")
        #expect(SteamStorePage.address(appID: 0) == nil)
    }
}
