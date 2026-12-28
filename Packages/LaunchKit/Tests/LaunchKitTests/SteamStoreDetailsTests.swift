import Foundation
import Testing

@testable import LaunchKit

struct SteamStoreDetailsTests {
    private static func details(_ fields: String) throws -> SteamStoreDetails {
        try #require(SteamStorePage.read(Data(#"{"730":{"data":{\#(fields)}}}"#.utf8), appID: 730)).details
    }

    @Test func readsWhatTheGameNeeds() throws {
        let details = try Self.details(
            #"""
            "pc_requirements":{"minimum":"<strong>Minimum:</strong><br><ul><li>Requires a 64-bit processor<br></li>
            <li><strong>OS *:</strong> Windows® 10*<br></li><li><strong>Memory:</strong> 8 GB RAM<br></li>
            <li><strong>Graphics:</strong> GTX 970 &amp; up</li>
            <li><strong>Storage:</strong> 115 GB available space</li></ul>"}
            """#.replacing("\n", with: ""))

        #expect(details.minimum?.system == "Windows 10")
        #expect(details.minimum?.memory == "8 GB")
        #expect(details.minimum?.graphics == "GTX 970 & up")
        #expect(details.minimum?.storage == "115 GB")
        #expect(details.minimum?.processor == nil)
        #expect(details.recommended == nil)
    }

    @Test func readsTheFactsAboutTheGame() throws {
        let details = try Self.details(
            #"""
            "developers":["Studio"],"publishers":["Label"],"release_date":{"coming_soon":false,"date":"27 Oct, 2022"},
            "categories":[{"id":2},{"id":9},{"id":36},{"id":55}],"controller_support":"full","required_age":"18",
            "content_descriptors":{"notes":"Violence"},"ext_user_account_notice":"Label Account (Supports Linking)",
            "supported_languages":"English<strong>*</strong>, French, German<br><strong>*</strong>languages with audio"
            """#)

        #expect(details.developers == ["Studio"])
        #expect(details.publishers == ["Label"])
        #expect(details.releaseDate == "27 Oct 2022")
        #expect(details.isPlayedAlone && details.isPlayedOnline && details.hasCoOp && !details.isAcrossPlatforms)
        #expect(details.controller == .full && details.takesPlayStationControllers)
        #expect(details.ageRating == 18)
        #expect(details.contentNotes == "Violence")
        #expect(details.extraAccount == "Label Account")
        #expect(details.languageCount == 3 && details.spokenLanguageCount == 1)
    }

    @Test func missingOrOddFieldsLeaveDetailsEmpty() throws {
        let details = try Self.details(
            #""pc_requirements":[],"required_age":0,"developers":"Studio","categories":null"#)

        #expect(details == SteamStoreDetails())
    }
}

struct SteamAntiCheatTests {
    private static func page(_ heading: String, _ entries: String) -> Data {
        Data(#"<p>x</p><div class="anticheat_section DRM_notice"><div>\#(heading)</div>\#(entries)</div>"#.utf8)
    }

    @Test func findsKernelLevelAntiCheat() {
        let page = Self.page(
            "Uses Kernel Level Anti-Cheat",
            #"<div class="anticheat_name">BattlEye<span> - Requires manual removal</span></div>"#)

        #expect(SteamAntiCheat.readKernelLevel(page) == SteamAntiCheat(name: "BattlEye", needsSecureBoot: false))
    }

    @Test func noticesGamesThatNeedSecureBoot() {
        let page = Self.page(
            "Uses Kernel Level Anti-Cheat",
            #"<div class="anticheat_name">RICOCHET Anti-Cheat<span></span></div>"#
                + #"<div class="anticheat_name">Boot Protection"#
                + "<span> - Requires both Secure Boot & TPM 2.0</span></div>")

        #expect(SteamAntiCheat.readKernelLevel(page) == SteamAntiCheat(name: "RICOCHET", needsSecureBoot: true))
    }

    @Test func ignoresOrdinaryAntiCheatAndPagesWithout() {
        let ordinary = Self.page(
            "Uses Anti-Cheat Software", #"<div class="anticheat_name">VAC (Valve Anti-Cheat)<span></span></div>"#)

        #expect(SteamAntiCheat.readKernelLevel(ordinary) == nil)
        #expect(SteamAntiCheat.readKernelLevel(Data("<html></html>".utf8)) == nil)
        #expect(SteamAntiCheat.readKernelLevel(Data([0xFF, 0xFE])) == nil)
    }

    @Test func asksOnlyAboutThePublicAppID() {
        #expect(
            SteamAntiCheat.pageAddress(appID: 730)?.absoluteString
                == "https://store.steampowered.com/app/730/?l=english")
        #expect(SteamAntiCheat.pageAddress(appID: 0) == nil)
    }
}
