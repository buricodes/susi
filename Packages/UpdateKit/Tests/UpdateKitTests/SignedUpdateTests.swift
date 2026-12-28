import CryptoKit
import Foundation
import Testing

@testable import UpdateKit

@Suite("Signed update")
struct SignedUpdateTests {
    private let key = Curve25519.Signing.PrivateKey()
    private let fingerprint = String(repeating: "b", count: 64)

    @Test("The app reads what the release tool signs")
    func roundTrip() throws {
        let version = try #require(AppVersion("0.3.0"))
        let signed = try SignedUpdate(
            version: version, sha256: fingerprint, minimumMacOS: 15, notes: ["Faster"], key: key)
        let signature = try #require(Data(base64Encoded: signed.signature))

        let update = try AppUpdate(signedDocument: signed.document, signature: signature, publicKey: key.publicKey)

        #expect(update.version == version)
        #expect(update.sha256 == fingerprint)
        #expect(update.notes == ["Faster"])
    }

    @Test("A document the app would refuse is not signed")
    func refusesBadFingerprint() throws {
        let version = try #require(AppVersion("0.3.0"))

        #expect(throws: UpdateError.self) {
            try SignedUpdate(version: version, sha256: "short", minimumMacOS: 15, notes: [], key: key)
        }
    }
}
