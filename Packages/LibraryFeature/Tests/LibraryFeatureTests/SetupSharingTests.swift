import CoreModels
import Foundation
import ProfileKit
import RuntimeKit
import Testing

@testable import LibraryFeature

struct SetupSharingTests {
    private static let sha = String(repeating: "ab", count: 32)

    private static func setup(_ entry: LibraryEntry, overrides: [String: GraphicsBackend] = [:]) -> SharedSetup {
        SharedSetup(
            entry: entry, backend: .dxmt, programOverrides: overrides, components: [.wineMono],
            executableSHA256: sha, runtimeVersion: "11.0", runtimeBuild: "wine-11.0-vulkan", host: .current(),
            testedOn: "2026-10-16")
    }

    private static let ownGame = LibraryEntry(
        id: GameID("own-game"), displayName: "Own Game", gameFolder: URL(filePath: "/Games/Own"),
        executableName: "Own.exe", arguments: ["-windowed"])

    @Test func makesAValidUntestedProfileAndADraftRecordLaidOutAsInTheRepository() throws {
        let files = try SetupSharing.files(
            for: Self.setup(Self.ownGame, overrides: ["launcher.exe": .wined3d]))
        #expect(Set(files.keys) == ["Profiles/own-game.json", "test-records/own-game/2026-10-16.json", "README.txt"])
        let profile = try ProfileValidator(supportedRuntimes: [WineRuntime.runtimeID])
            .validate(try #require(files["Profiles/own-game.json"]))
        #expect(profile.document.compatibility.status == .untested)
        #expect(profile.document.graphics.programOverrides == ["launcher.exe": .wined3d])
        #expect(profile.document.launch?.arguments == ["-windowed"])
        let record = try JSONDecoder().decode(
            TestRecord.self, from: try #require(files["test-records/own-game/2026-10-16.json"]))
        #expect(record.configuration.executableSHA256 == Self.sha)
        #expect(record.steps.filter { $0.result == .pass }.map(\.step) == [.configuration])
    }

    @Test func identifiesSteamGamesByTheirApp() throws {
        var entry = Self.ownGame
        entry.steamAppID = 3_132_990
        let profile = SetupSharing.profile(for: Self.setup(entry))
        #expect((profile["identifiers"] as? [String: Any])?["steamAppId"] as? Int == 3_132_990)
        #expect((profile["installation"] as? [String: Any])?["method"] as? String == "steam")
    }

    @Test func countsAGoodRunAsAPassedLaunchOnly() throws {
        var entry = Self.ownGame
        entry.goodRun = GoodRun(backend: .dxmt, minutes: 25, endedAt: Date())
        let files = try SetupSharing.files(for: Self.setup(entry))
        let record = try JSONDecoder().decode(
            TestRecord.self, from: try #require(files["test-records/own-game/2026-10-16.json"]))
        #expect(record.steps.filter { $0.result == .pass }.map(\.step) == [.configuration, .launch])
        #expect(record.steps.first { $0.step == .play }?.result == .notRun)
    }

    @Test func readsTheVersionNumberFromARuntimeVersion() {
        #expect(SetupSharing.versionNumber(in: "wine-11.0 (Staging)") == "11.0")
        #expect(SetupSharing.versionNumber(in: "unknown") == "unknown")
    }
}
