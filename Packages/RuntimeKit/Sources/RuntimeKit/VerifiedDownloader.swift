import CoreModels
import Foundation

public protocol ComponentSource: Sendable {
    func file(for installer: WindowsComponent.Installer) async throws -> URL
}

public struct VerifiedDownloader: ComponentSource {
    private let cacheFolder: URL
    private let https: HTTPSDownload

    public init(
        cacheFolder: URL, allowedHosts: Set<String> = WindowsComponent.allowedHosts,
        fetch: @escaping @Sendable (URL) async throws -> (URL, URLResponse) = HTTPSDownload.sessionDownload
    ) {
        self.cacheFolder = cacheFolder
        self.https = HTTPSDownload(allowedHosts: allowedHosts, fetch: fetch)
    }

    public func file(for installer: WindowsComponent.Installer) async throws -> URL {
        try await file(at: installer.address, sha256: installer.sha256)
    }

    public func file(at address: String, sha256: String) async throws -> URL {
        let source = try https.checkedSource(address)
        let cached = cacheFolder.appending(path: "\(sha256)-\(source.lastPathComponent)")
        if FileManager.default.fileExists(atPath: cached.path), try FileFingerprint.sha256(of: cached) == sha256 {
            return cached
        }
        let downloaded = try await https.download(source)
        defer { try? FileManager.default.removeItem(at: downloaded) }
        let actual = try FileFingerprint.sha256(of: downloaded)
        guard actual == sha256 else {
            throw RuntimeError.checksumMismatch(address: address, expected: sha256, actual: actual)
        }
        do {
            try FileManager.default.createDirectory(at: cacheFolder, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: cached.path) {
                try FileManager.default.removeItem(at: cached)
            }
            try FileManager.default.moveItem(at: downloaded, to: cached)
        } catch {
            throw RuntimeError.downloadFailed(address: address, reason: "\(error)")
        }
        return cached
    }
}
