import CoreModels
import Foundation
import ProfileKit
import Testing

struct ProfileCatalogueTests {
    private static let repository = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../..").standardizedFileURL
    private let folder: URL

    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "ProfileCatalogueTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    @Test func everyProfileInTheRepositoryIsValid() {
        let validator = ProfileValidator(
            supportedRuntimes: [RuntimeID("wine")], testRecords: TestRecordLoader(root: Self.repository))
        let catalogue = ProfileCatalogue.load(from: Self.repository.appending(path: "Profiles"), validator: validator)
        #expect(catalogue.rejections == [])
        #expect(!catalogue.profiles.isEmpty)
    }

    @Test func findsAProfileByExecutableFingerprint() throws {
        try JSONSerialization.data(withJSONObject: ProfileSamples.valid()).write(
            to: folder.appending(path: "game.json"))
        let catalogue = ProfileCatalogue.load(from: folder, validator: ProfileSamples.validator)
        let fingerprint = String(repeating: "A", count: 64)
        #expect(catalogue.profile(matchingSHA256: fingerprint)?.profileID == ProfileID("example-game"))
        #expect(catalogue.profile(matchingSHA256: String(repeating: "b", count: 64)) == nil)
    }

    @Test func findsAProfileBySteamAppID() throws {
        var profile = ProfileSamples.valid()
        profile["identifiers"] = ["steamAppId": 2_709_570]
        try JSONSerialization.data(withJSONObject: profile).write(to: folder.appending(path: "game.json"))
        let catalogue = ProfileCatalogue.load(from: folder, validator: ProfileSamples.validator)
        #expect(catalogue.profile(matchingSteamAppID: 2_709_570)?.profileID == ProfileID("example-game"))
        #expect(catalogue.profile(matchingSteamAppID: 1) == nil)
    }

    @Test func gathersProgramArgumentsFromEveryProfile() throws {
        for (name, program) in [("first", "First.exe"), ("second", "Second.exe")] {
            let profile = ProfileSamples.setting([program: ["-windowed"]], at: ["launch", "programArguments"])
            try JSONSerialization.data(withJSONObject: profile).write(to: folder.appending(path: "\(name).json"))
        }
        let catalogue = ProfileCatalogue.load(from: folder, validator: ProfileSamples.validator)
        #expect(catalogue.programArguments == ["First.exe": ["-windowed"], "Second.exe": ["-windowed"]])
    }

    @Test func skipsAndReportsInvalidProfiles() throws {
        try Data("{ not json".utf8).write(to: folder.appending(path: "broken.json"))
        try Data("ignored".utf8).write(to: folder.appending(path: "notes.txt"))
        let catalogue = ProfileCatalogue.load(from: folder, validator: ProfileSamples.validator)
        #expect(catalogue.profiles.isEmpty)
        #expect(catalogue.rejections.map(\.file) == ["broken.json"])
    }

    @Test func fingerprintsFilesWithSHA256() throws {
        let file = folder.appending(path: "hello.exe")
        try Data("hello".utf8).write(to: file)
        #expect(
            try FileFingerprint.sha256(of: file)
                == "2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824")
    }
}
