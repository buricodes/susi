import CoreModels
import Foundation
import Testing

@testable import UpdateKit

struct UpdateInstallerTests {
    @Test func replacesTheOldAppAndLeavesNothingBehind() async throws {
        let fixture = try ReleaseFixture()
        defer { fixture.remove() }
        let app = try fixture.app(in: "Applications", version: "0.2.1")
        try await install("0.3.0", from: fixture.app(in: "new", version: "0.3.0"), over: app, with: fixture)
        #expect(fixture.version(of: app) == "0.3.0")
        #expect(try contents(of: app.deletingLastPathComponent()) == ["Susi.app"])
        #expect(try contents(of: fixture.folder.appending(path: "Downloads")) == [])
    }

    @Test func keepsTheOldAppWhenTheDownloadWasChanged() async throws {
        let fixture = try ReleaseFixture()
        defer { fixture.remove() }
        let app = try fixture.app(in: "Applications", version: "0.2.1")
        let image = try fixture.image(of: fixture.app(in: "new", version: "0.3.0"))
        await #expect(throws: UpdateError.self) {
            try await install(
                "0.3.0", image: image, sha256: String(repeating: "b", count: 64), over: app, with: fixture)
        }
        try expectUntouched(app, in: fixture)
    }

    @Test func keepsTheOldAppWhenTheVersionInsideDiffers() async throws {
        let fixture = try ReleaseFixture()
        defer { fixture.remove() }
        let app = try fixture.app(in: "Applications", version: "0.2.1")
        await #expect(throws: UpdateError.untrusted(reason: "the download is version 0.2.0")) {
            try await install("0.3.0", from: fixture.app(in: "new", version: "0.2.0"), over: app, with: fixture)
        }
        try expectUntouched(app, in: fixture)
    }

    @Test func keepsTheOldAppWhenTheDownloadIsAnotherApp() async throws {
        let fixture = try ReleaseFixture()
        defer { fixture.remove() }
        let app = try fixture.app(in: "Applications", version: "0.2.1")
        await #expect(throws: UpdateError.untrusted(reason: "the download holds a different app")) {
            try await install(
                "0.3.0", from: fixture.app(in: "new", version: "0.3.0", identifier: "dev.other"), over: app,
                with: fixture)
        }
        try expectUntouched(app, in: fixture)
    }

    @Test func keepsTheOldAppWhenTheNewOneIsDamaged() async throws {
        let fixture = try ReleaseFixture()
        defer { fixture.remove() }
        let app = try fixture.app(in: "Applications", version: "0.2.1")
        let damaged = try fixture.app(in: "new", version: "0.3.0")
        try Data("changed".utf8).write(to: damaged.appending(path: "Contents/MacOS/Susi"))
        await #expect(throws: UpdateError.self) {
            try await install("0.3.0", from: damaged, over: app, with: fixture)
        }
        try expectUntouched(app, in: fixture)
    }

    @Test func doesNotUpdateACopyMacOSRunsFromATemporaryPlace() {
        #expect(!UpdateInstaller.canReplace(URL(filePath: "/private/var/folders/AppTranslocation/A/d/Susi.app")))
        #expect(!UpdateInstaller.canReplace(URL(filePath: "/System/Applications/Susi.app")))
    }

    private func install(_ version: String, from newApp: URL, over app: URL, with fixture: ReleaseFixture) async throws
    {
        let image = try fixture.image(of: newApp)
        try await install(
            version, image: image, sha256: FileFingerprint.sha256(of: image), over: app, with: fixture)
    }

    private func install(
        _ version: String, image: URL, sha256: String, over app: URL, with fixture: ReleaseFixture
    ) async throws {
        let source = try fixture.source(document: fixture.document(version: version, sha256: sha256), image: image)
        let update = try #require(try await source.update(newerThan: ReleaseFixture.installedVersion(), macOS: 15))
        try await UpdateInstaller(source: source).install(update, replacing: app)
    }

    private func expectUntouched(_ app: URL, in fixture: ReleaseFixture) throws {
        #expect(fixture.version(of: app) == "0.2.1")
        #expect(try contents(of: app.deletingLastPathComponent()) == ["Susi.app"])
    }

    private func contents(of folder: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path)
    }
}
