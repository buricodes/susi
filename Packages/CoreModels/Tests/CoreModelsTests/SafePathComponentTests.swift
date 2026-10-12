import CoreModels
import Testing

struct SafePathComponentTests {
    @Test(arguments: ["example-game", "game.json", "Game 2", "über"])
    func acceptsOrdinaryNames(name: String) {
        #expect(SafePathComponent(name)?.value == name)
    }

    @Test(arguments: ["", ".", "..", "../escape", "a/b", #"a\b"#, "a:b", "line\nbreak", "tab\tname"])
    func rejectsNamesThatCouldEscapeADirectory(name: String) {
        #expect(SafePathComponent(name) == nil)
    }
}
