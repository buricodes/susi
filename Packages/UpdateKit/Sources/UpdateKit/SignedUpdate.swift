import CryptoKit
import Foundation

public struct SignedUpdate: Sendable {
    public let document: Data
    public let signature: Data

    public init(
        version: AppVersion, sha256: String, minimumMacOS: Int, notes: [String], key: Curve25519.Signing.PrivateKey
    ) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        document = try encoder.encode(
            AppUpdate.Document(
                version: version.description, sha256: sha256, minimumMacOS: minimumMacOS, notes: notes))
        signature = Data(try key.signature(for: document).base64EncodedString().utf8)
        _ = try AppUpdate(
            signedDocument: document, signature: key.signature(for: document), publicKey: key.publicKey)
    }

    public func write(to folder: URL) throws {
        try document.write(to: folder.appending(path: ReleaseSource.documentName))
        try signature.write(to: folder.appending(path: ReleaseSource.signatureName))
    }
}
