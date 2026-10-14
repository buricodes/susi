import Testing

@testable import LaunchKit

struct SteamKeyValuesTests {
    @Test func readsNestedSectionsAndText() throws {
        let text = """
            "AppState"
            {
                "appid"     "2709570"
                "Name"      "Supermarket Together"
                "InstalledDepots" { "2709571" { "size" "11030555974" } }
            }
            """
        let state = try #require(SteamKeyValues.parse(text)?.section("appstate"))
        #expect(state.text("appid") == "2709570")
        #expect(state.text("name") == "Supermarket Together")
        #expect(state.section("installeddepots")?.section("2709571")?.text("size") == "11030555974")
    }

    @Test func readsEscapesCommentsAndUnquotedText() throws {
        let text = """
            // written by Steam
            "libraryfolders" { "0" { "path" "C:\\\\Program Files (x86)\\\\Steam" label unquoted } }
            """
        let library = try #require(SteamKeyValues.parse(text)?.section("libraryfolders")?.sections.first)
        #expect(library.text("path") == #"C:\Program Files (x86)\Steam"#)
        #expect(library.text("label") == "unquoted")
    }

    @Test func keepsTheFirstValueOfARepeatedKey() {
        #expect(SteamKeyValues.parse(#""a" "first" "A" "second""#)?.text("a") == "first")
    }

    @Test(arguments: [
        #""AppState" { "appid" "1""#, #""AppState" { "appid" }"#, #"}"#, #""key" "unterminated"#, #"{ "a" "b" }"#,
    ])
    func rejectsMalformedText(_ text: String) {
        #expect(SteamKeyValues.parse(text) == nil)
    }

    @Test func rejectsSectionsNestedTooDeeply() {
        let depth = SteamKeyValues.maximumDepth + 2
        let text = String(repeating: #""a" { "#, count: depth) + String(repeating: "} ", count: depth)
        #expect(SteamKeyValues.parse(text) == nil)
    }
}
