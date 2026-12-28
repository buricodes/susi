import LaunchKit
import Testing

@testable import LibraryFeature

@MainActor
struct StoreItemDetailsTests {
    @Test func showsOnlyTheFactsSteamGives() {
        var details = SteamStoreDetails()
        #expect(StoreItemDetails.stats(of: details, freeSpace: 1).isEmpty)

        details.categories = [2, 36, 9]
        details.ageRating = 18
        let stats = StoreItemDetails.stats(of: details, freeSpace: nil)

        #expect(stats.map(\.title) == ["Players", "Age rating"])
        #expect(stats.first == Stat(title: "Players", value: "Solo and online", detail: "Co-op"))
    }

    @Test func warnsMoreStronglyWhenSecureBootIsNeeded() {
        let certain = AntiCheatNotice(
            antiCheat: SteamAntiCheat(name: "RICOCHET", needsSecureBoot: true), storage: "115 GB", isInstalled: false)
        let possible = AntiCheatNotice(
            antiCheat: SteamAntiCheat(name: "BattlEye", needsSecureBoot: false), storage: "72 GB", isInstalled: true)

        #expect(certain.title == "Not expected to work on a Mac")
        #expect(certain.explanation.hasSuffix("Check before downloading 115 GB."))
        #expect(possible.title != certain.title)
        #expect(!possible.explanation.contains("downloading"))
    }
}
