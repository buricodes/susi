import CoreModels
import Foundation
import ProfileKit
import Testing

@testable import LaunchKit

struct LaunchPreparationTests {
    private let folder: URL

    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "LaunchPreparationTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data().write(to: folder.appending(path: "Game.exe"))
    }

    private func request(overlay: Bool = false, opensFromDesktop: Bool = false) throws -> LaunchRequest {
        let json = """
            {"schemaVersion": 1, "profileId": "some-game", "profileVersion": 1, "displayName": "Some Game",
             "installation": {"method": "existingFolder", "executableRelativePath": "Game.exe"},
             "runtime": {"runtimeId": "wine"}, "graphics": {"backend": "dxmt"}, "compatibility": {"status": "untested"}}
            """
        let profile = try ProfileValidator(supportedRuntimes: [RuntimeID("wine")]).validate(Data(json.utf8))
        return LaunchRequest(
            gameID: GameID("some-game"), profile: profile, gameFolder: folder, showsPerformanceOverlay: overlay,
            opensFromDesktop: opensFromDesktop)
    }

    @Test func opensFromTheDesktopOnlyWhenAsked() throws {
        #expect(try LaunchPreparation.program(for: request(opensFromDesktop: true)).opensFromDesktop)
        #expect(try !LaunchPreparation.program(for: request()).opensFromDesktop)
    }

    @Test func turnsOnApplesOverlayOnlyWhenAsked() throws {
        #expect(try LaunchPreparation.program(for: request(overlay: true)).environment["MTL_HUD_ENABLED"] == "1")
        #expect(try LaunchPreparation.program(for: request(overlay: false)).environment["MTL_HUD_ENABLED"] == nil)
    }
}
