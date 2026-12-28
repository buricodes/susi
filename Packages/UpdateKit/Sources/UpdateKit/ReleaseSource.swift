import CryptoKit
import Foundation
import RuntimeKit

public struct ReleaseSource: Sendable {
    public typealias Fetch = @Sendable (URL) async throws -> (URL, URLResponse)

    static let releases = "https://github.com/buricodes/susi/releases"
    public static let releasesPage = URL(string: releases)
    static let allowedHosts: Set<String> = ["github.com"]
    static let documentName = "update.json"
    static let signatureName = "update.json.sig"
    static let imageName = "Susi.dmg"

    private let publicKey: Curve25519.Signing.PublicKey
    private let folder: URL
    private let fetch: Fetch

    public init(
        publicKey: Curve25519.Signing.PublicKey, folder: URL, fetch: @escaping Fetch = ReleaseSource.freshDownload
    ) {
        self.publicKey = publicKey
        self.folder = folder
        self.fetch = fetch
    }

    public func update(newerThan current: AppVersion, macOS: Int) async throws -> AppUpdate? {
        let document = try await contents(of: Self.documentName)
        let encodedSignature = String(bytes: try await contents(of: Self.signatureName), encoding: .utf8) ?? ""
        guard let signature = Data(base64Encoded: encodedSignature.trimmingCharacters(in: .whitespacesAndNewlines))
        else {
            throw UpdateError.untrusted(reason: "the signature is not readable")
        }
        let update = try AppUpdate(signedDocument: document, signature: signature, publicKey: publicKey)
        return update.version > current && update.minimumMacOS <= macOS ? update : nil
    }

    func image(for update: AppUpdate) async throws -> URL {
        let downloader = VerifiedDownloader(cacheFolder: folder, allowedHosts: Self.allowedHosts, fetch: fetch)
        do {
            return try await downloader.file(
                at: "\(Self.releases)/download/v\(update.version)/\(Self.imageName)", sha256: update.sha256)
        } catch let error as RuntimeError {
            throw UpdateError.downloadFailed(reason: error.technicalDetail)
        }
    }

    private func contents(of name: String) async throws -> Data {
        let downloader = InstallerDownloader(folder: folder, allowedHosts: Self.allowedHosts, fetch: fetch)
        do {
            let download = try await downloader.download("\(Self.releases)/latest/download/\(name)")
            defer { try? FileManager.default.removeItem(at: download.file) }
            return try Data(contentsOf: download.file)
        } catch let error as RuntimeError {
            throw UpdateError.checkFailed(reason: error.technicalDetail)
        }
    }

    public static func freshDownload(_ url: URL) async throws -> (URL, URLResponse) {
        try await URLSession(configuration: .ephemeral).download(from: url)
    }
}
