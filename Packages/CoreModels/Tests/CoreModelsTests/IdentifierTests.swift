import CoreModels
import Foundation
import Testing

struct IdentifierTests {
    @Test func encodesAsPlainString() throws {
        let data = try JSONEncoder().encode(GameID("example-game"))
        #expect(String(bytes: data, encoding: .utf8) == "\"example-game\"")
    }

    @Test func decodesFromPlainString() throws {
        let identifier = try JSONDecoder().decode(RuntimeID.self, from: Data("\"wine\"".utf8))
        #expect(identifier == RuntimeID("wine"))
    }

    @Test func describesItselfWithItsRawValue() {
        #expect(PrefixID("prefix-1").description == "prefix-1")
    }

    @Test func equalityComparesRawValues() {
        #expect(ProfileID("a") == ProfileID("a"))
        #expect(ProfileID("a") != ProfileID("b"))
    }
}
