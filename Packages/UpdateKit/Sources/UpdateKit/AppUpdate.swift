import CryptoKit
import Foundation

public struct AppUpdate: Sendable, Equatable {
    static let maximumSize = 64 * 1024
    static let fingerprintLength = 64

    private struct Document: Decodable {
        let version: String
        let sha256: String
        let minimumMacOS: Int
        let notes: [String]
    }

    public let version: AppVersion
    public let sha256: String
    public let minimumMacOS: Int
    public let notes: [String]

    init(signedDocument data: Data, signature: Data, publicKey: Curve25519.Signing.PublicKey) throws {
        guard data.count <= Self.maximumSize, publicKey.isValidSignature(signature, for: data) else {
            throw UpdateError.untrusted(reason: "the update description is not signed by Susi's key")
        }
        guard let document = try? JSONDecoder().decode(Document.self, from: data),
            let version = AppVersion(document.version), Self.isFingerprint(document.sha256)
        else {
            throw UpdateError.untrusted(reason: "the update description is not valid")
        }
        self.version = version
        sha256 = document.sha256
        minimumMacOS = document.minimumMacOS
        notes = document.notes
    }

    private static func isFingerprint(_ text: String) -> Bool {
        text.count == fingerprintLength && text.allSatisfy { "0123456789abcdef".contains($0) }
    }
}
