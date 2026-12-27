import CoreModels
import Foundation
import Testing

@testable import LibraryFeature

struct UserProfileBuilderTests {
    @Test(arguments: [
        ("Example Game", "example-game"), ("Café Racer: Édition 2!", "cafe-racer-edition-2"), ("Go", "game-go"),
        ("!!!", "game"),
    ])
    func turnsNamesIntoProfileIdentifiers(name: String, expected: String) {
        #expect(UserProfileBuilder.identifier(for: name, avoiding: []) == GameID(expected))
    }

    @Test func avoidsIdentifiersAlreadyInUse() {
        let existing: Set = [GameID("example-game"), GameID("example-game-2")]
        #expect(UserProfileBuilder.identifier(for: "Example Game", avoiding: existing) == GameID("example-game-3"))
    }

    @Test func keepsLongNamesWithinTheIdentifierLimit() {
        let identifier = UserProfileBuilder.identifier(for: String(repeating: "word ", count: 40), avoiding: [])
        #expect((3...64).contains(identifier.rawValue.count))
    }

    @Test func passesReviewedProgramArgumentsIntoTheProfile() throws {
        let store = LibraryEntry(
            id: GameID("store"), displayName: "Store", gameFolder: URL(filePath: "/Store"), executableName: "Store.exe",
            arguments: [])
        let rules = ["PlayGame.exe": ["-windowed"]]
        let profile = try UserProfileBuilder.validatedProfile(
            for: store, runtimeID: RuntimeID("wine"), programArguments: rules)
        #expect(profile.document.launch?.programArguments == rules)
    }

    @Test func buildsAProfileThatPassesValidation() throws {
        let entry = LibraryEntry(
            id: GameID("example-game"), displayName: "Example Game", gameFolder: URL(filePath: "/Games/Example"),
            executableName: "Game.exe", arguments: ["-windowed"])
        let profile = try UserProfileBuilder.validatedProfile(for: entry, runtimeID: RuntimeID("wine"))
        #expect(profile.document.launch?.arguments == ["-windowed"])
        #expect(profile.document.graphics.backend == .dxmt)
        #expect(profile.document.compatibility.status == .untested)
    }

    @Test(arguments: [("Game\u{0007}", "Game.exe"), ("Example", "Game.sh"), ("Example", "../Game.exe")])
    func rejectsEntriesTheValidatorWouldRefuse(name: String, executable: String) {
        let entry = LibraryEntry(
            id: GameID("example-game"), displayName: name, gameFolder: URL(filePath: "/Games"),
            executableName: executable,
            arguments: [])
        #expect(throws: (any Error).self) {
            try UserProfileBuilder.validatedProfile(for: entry, runtimeID: RuntimeID("wine"))
        }
    }

    @Test func carriesGraphicsSettingsIntoTheProfile() throws {
        let entry = LibraryEntry(
            id: GameID("superposition"), displayName: "Superposition",
            gameFolder: URL(filePath: "/Games/Superposition"),
            executableName: "Superposition.exe", arguments: [], graphicsBackend: .dxmt,
            programBackends: ["launcher.exe": .wined3d])
        let graphics = try UserProfileBuilder.validatedProfile(for: entry, runtimeID: RuntimeID("wine")).document
            .graphics
        #expect(graphics.backend == .dxmt)
        #expect(graphics.programOverrides == ["launcher.exe": .wined3d])
    }

    @Test func readsLibrariesSavedBeforeGraphicsSettingsExisted() throws {
        let json =
            #"{"id":"g","displayName":"G","gameFolder":"file:///G/","executableName":"G.exe","arguments":[]}"#
        let entry = try JSONDecoder().decode(LibraryEntry.self, from: Data(json.utf8))
        #expect(entry.effectiveGraphicsBackend == .dxmt)
        #expect(entry.programBackends == nil)
    }

    @Test func carriesWindowsComponentsIntoTheProfile() throws {
        var entry = LibraryEntry(
            id: GameID("example-game"), displayName: "Example Game", gameFolder: URL(filePath: "/Games/Example"),
            executableName: "Game.exe", arguments: [])
        entry.components = [.vcrun2022]
        #expect(
            try UserProfileBuilder.validatedProfile(for: entry, runtimeID: RuntimeID("wine")).components == [.vcrun2022]
        )
    }
}
