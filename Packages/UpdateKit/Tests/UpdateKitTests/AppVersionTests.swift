import Testing

@testable import UpdateKit

struct AppVersionTests {
    @Test func comparesNumbersRatherThanText() throws {
        #expect(try #require(AppVersion("0.10.0")) > #require(AppVersion("0.9.9")))
        #expect(try #require(AppVersion("1.0.0")) > #require(AppVersion("0.99.99")))
        #expect(AppVersion("0.2.1") == AppVersion("0.2.1"))
    }

    @Test(arguments: ["", "1", "1.2", "1.2.3.4", "v1.2.3", "1.2.x", "1..3", "-1.2.3", "1.2.3/../4", "1.2.٣"])
    func rejectsAnythingButThreeNumbers(text: String) {
        #expect(AppVersion(text) == nil)
    }
}
