import CryptoKit
import Foundation
import Testing

@testable import UpdateKit

struct ReleaseSourceTests {
    @Test func offersANewerSignedVersion() async throws {
        let fixture = try ReleaseFixture()
        defer { fixture.remove() }
        let source = try fixture.source(document: fixture.document(version: "0.3.0"))
        let update = try await source.update(newerThan: ReleaseFixture.installedVersion(), macOS: 15)
        #expect(update?.version.description == "0.3.0")
        #expect(update?.notes == ["Faster"])
    }

    @Test(arguments: ["0.2.1", "0.2.0"])
    func offersNothingForTheSameOrAnOlderVersion(version: String) async throws {
        let fixture = try ReleaseFixture()
        defer { fixture.remove() }
        let source = try fixture.source(document: fixture.document(version: version))
        #expect(try await source.update(newerThan: ReleaseFixture.installedVersion(), macOS: 15) == nil)
    }

    @Test func offersNothingThatNeedsANewerMacOS() async throws {
        let fixture = try ReleaseFixture()
        defer { fixture.remove() }
        let source = try fixture.source(document: fixture.document(version: "0.3.0", macOS: 26))
        #expect(try await source.update(newerThan: ReleaseFixture.installedVersion(), macOS: 15) == nil)
    }

    @Test func refusesADescriptionSignedByAnotherKey() async throws {
        let fixture = try ReleaseFixture()
        defer { fixture.remove() }
        let source = try fixture.source(
            document: fixture.document(version: "9.0.0"), signedBy: Curve25519.Signing.PrivateKey())
        await #expect(throws: UpdateError.untrusted(reason: "the update description is not signed by Susi's key")) {
            try await source.update(newerThan: ReleaseFixture.installedVersion(), macOS: 15)
        }
    }

    @Test(arguments: ["../../evil", "0.3", "0.3.0 "])
    func refusesASignedDescriptionWithAnUnsafeVersion(version: String) async throws {
        let fixture = try ReleaseFixture()
        defer { fixture.remove() }
        let source = try fixture.source(document: fixture.document(version: version))
        await #expect(throws: UpdateError.untrusted(reason: "the update description is not valid")) {
            try await source.update(newerThan: ReleaseFixture.installedVersion(), macOS: 15)
        }
    }

    @Test func reportsAFailedCheck() async throws {
        let source = ReleaseSource(
            publicKey: Curve25519.Signing.PrivateKey().publicKey, folder: FileManager.default.temporaryDirectory
        ) { _ in throw URLError(.notConnectedToInternet) }
        await #expect {
            try await source.update(newerThan: ReleaseFixture.installedVersion(), macOS: 15)
        } throws: { error in
            if case UpdateError.checkFailed = error { true } else { false }
        }
    }
}
