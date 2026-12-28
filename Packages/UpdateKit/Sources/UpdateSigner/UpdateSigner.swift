import CryptoKit
import Foundation
import UpdateKit

struct SignerError: Error {
    let message: String
}

@main
enum UpdateSigner {
    private static let usage = """
        Usage: update-signer create-key
               update-signer public-key
               update-signer sign <Susi.dmg> <version> <minimum macOS> <output folder> < notes, one on each line
        """

    static func main() {
        do {
            try run(Array(CommandLine.arguments.dropFirst()))
        } catch {
            let message = (error as? SignerError)?.message ?? "\(error)"
            FileHandle.standardError.write(Data((message + "\n").utf8))
            exit(1)
        }
    }

    private static func run(_ arguments: [String]) throws {
        switch arguments.first {
        case "create-key" where arguments.count == 1:
            printPublicKey(of: try SigningKeychain.createKey())
        case "public-key" where arguments.count == 1:
            printPublicKey(of: try SigningKeychain.key())
        case "sign" where arguments.count == 5:
            try sign(image: arguments[1], version: arguments[2], minimumMacOS: arguments[3], folder: arguments[4])
        default:
            throw SignerError(message: usage)
        }
    }

    private static func sign(image: String, version: String, minimumMacOS: String, folder: String) throws {
        guard let version = AppVersion(version), let minimumMacOS = Int(minimumMacOS) else {
            throw SignerError(message: usage)
        }
        let image = try Data(contentsOf: URL(filePath: image), options: .mappedIfSafe)
        let notes = String(bytes: FileHandle.standardInput.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let update = try SignedUpdate(
            version: version, sha256: SHA256.hash(data: image).map { String(format: "%02x", $0) }.joined(),
            minimumMacOS: minimumMacOS, notes: notes.split(separator: "\n").map(String.init),
            key: SigningKeychain.key())
        try update.write(to: URL(filePath: folder))
    }

    private static func printPublicKey(of key: Curve25519.Signing.PrivateKey) {
        print(key.publicKey.rawRepresentation.base64EncodedString())
    }
}
