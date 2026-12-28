import CryptoKit
import Foundation
import Security

enum SigningKeychain {
    private static var item: [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: "dev.susi.update-signing",
            kSecAttrAccount: "ed25519",
        ]
    }

    static func createKey() throws -> Curve25519.Signing.PrivateKey {
        let key = Curve25519.Signing.PrivateKey()
        var attributes = item
        attributes[kSecAttrLabel] = "Susi update signing key"
        attributes[kSecValueData] = Data(key.rawRepresentation.base64EncodedString().utf8)
        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status != errSecDuplicateItem else {
            throw SignerError(message: "A signing key already exists in this Mac's Keychain. It was not changed.")
        }
        try check(status)
        return key
    }

    static func key() throws -> Curve25519.Signing.PrivateKey {
        var query = item
        query[kSecReturnData] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status != errSecItemNotFound else {
            throw SignerError(message: "This Mac's Keychain has no signing key for Susi.")
        }
        try check(status)
        guard let text = result as? Data, let raw = Data(base64Encoded: text) else {
            throw SignerError(message: "The signing key in the Keychain is not readable.")
        }
        return try Curve25519.Signing.PrivateKey(rawRepresentation: raw)
    }

    private static func check(_ status: OSStatus) throws {
        guard status == errSecSuccess else {
            let reason = SecCopyErrorMessageString(status, nil) as String? ?? "error \(status)"
            throw SignerError(message: "The Keychain refused: \(reason)")
        }
    }
}
