import Foundation
import ProfileKit
import Testing

struct ExecutablePathTests {
    private let temporary: URL

    init() throws {
        temporary = FileManager.default.temporaryDirectory.appending(path: "ProfileKitTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: true)
    }

    @Test func resolvesTheExecutableInsideTheGameFolder() throws {
        let game = temporary.appending(path: "Game")
        let profile = try ProfileSamples.validate(ProfileSamples.valid())
        let executable = try profile.executableURL(inGameFolder: game)
        #expect(executable.path.hasSuffix("/Game/ExampleGame/Binaries/Win64/ExampleGame.exe"))
        try FileManager.default.removeItem(at: temporary)
    }

    @Test func refusesSymlinksThatLeaveTheGameFolder() throws {
        let game = temporary.appending(path: "Game")
        let outside = temporary.appending(path: "Outside")
        try FileManager.default.createDirectory(at: game, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: outside, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: game.appending(path: "ExampleGame"), withDestinationURL: outside)
        let profile = try ProfileSamples.validate(ProfileSamples.valid())
        #expect(throws: ProfileValidationError.pathOutsideGameFolder("ExampleGame/Binaries/Win64/ExampleGame.exe")) {
            try profile.executableURL(inGameFolder: game)
        }
        try FileManager.default.removeItem(at: temporary)
    }

    @Test func refusesBrokenSymlinksInsideTheGameFolder() throws {
        let game = temporary.appending(path: "Game")
        try FileManager.default.createDirectory(at: game, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(
            at: game.appending(path: "ExampleGame"), withDestinationURL: temporary.appending(path: "NotYetCreated"))
        let profile = try ProfileSamples.validate(ProfileSamples.valid())
        #expect(throws: ProfileValidationError.pathOutsideGameFolder("ExampleGame/Binaries/Win64/ExampleGame.exe")) {
            try profile.executableURL(inGameFolder: game)
        }
        try FileManager.default.removeItem(at: temporary)
    }
}
