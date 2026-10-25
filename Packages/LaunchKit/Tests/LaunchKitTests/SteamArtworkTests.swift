import Foundation
import LaunchKit
import Testing

struct SteamArtworkTests {
    private func cacheFolder(_ fixture: SteamPrefixFixture, appID: String) throws -> URL {
        let folder = fixture.client.appending(path: "appcache/librarycache/\(appID)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    @Test func findsTheCoverSteamCached() throws {
        let fixture = try SteamPrefixFixture()
        let cover = try cacheFolder(fixture, appID: "730").appending(path: "library_600x900.jpg")
        try Data([1]).write(to: cover)

        let found = SteamArtwork.image(.cover, appID: 730, in: fixture.wineprefix)

        #expect(found?.standardizedFileURL == cover.standardizedFileURL)
    }

    @Test func findsArtworkInAHashedSubfolder() throws {
        let fixture = try SteamPrefixFixture()
        let hashed = try cacheFolder(fixture, appID: "70").appending(path: "5106abd9c1187a97")
        try FileManager.default.createDirectory(at: hashed, withIntermediateDirectories: true)
        try Data([1]).write(to: hashed.appending(path: "library_hero.jpg"))

        let found = SteamArtwork.image(.hero, appID: 70, in: fixture.wineprefix)

        #expect(found?.lastPathComponent == "library_hero.jpg")
    }

    @Test func returnsNothingWhenSteamHasNoArtwork() throws {
        let fixture = try SteamPrefixFixture()
        _ = try cacheFolder(fixture, appID: "80")

        #expect(SteamArtwork.image(.cover, appID: 80, in: fixture.wineprefix) == nil)
        #expect(SteamArtwork.image(.cover, appID: 0, in: fixture.wineprefix) == nil)
    }

    @Test func ignoresArtworkLinkedFromOutsideTheCache() throws {
        let fixture = try SteamPrefixFixture()
        let outside = fixture.root.appending(path: "secret.jpg")
        try Data([1]).write(to: outside)
        let folder = try cacheFolder(fixture, appID: "90")
        try FileManager.default.createSymbolicLink(
            at: folder.appending(path: "library_600x900.jpg"), withDestinationURL: outside)

        #expect(SteamArtwork.image(.cover, appID: 90, in: fixture.wineprefix) == nil)
    }
}
