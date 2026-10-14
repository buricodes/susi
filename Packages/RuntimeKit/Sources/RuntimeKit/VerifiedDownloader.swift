import CoreModels
import Foundation

public protocol ComponentSource: Sendable {
    func file(for installer: WindowsComponent.Installer) async throws -> URL
}

public struct VerifiedDownloader: ComponentSource {
    private let cacheFolder: URL
    private let https: HTTPSDownload

    public init(
        cacheFolder: URL,
        fetch: @escaping @Sendable (URL) async throws -> (URL, URLResponse) = HTTPSDownload.sessionDownload
    ) {
        self.cacheFolder = cacheFolder
        self.https = HTTPSDownload(allowedHosts: [WindowsComponent.allowedHost], fetch: fetch)
    }

    public func file(for installer: WindowsComponent.Installer) async throws -> URL {
        let source = try https.checkedSource(installer.address)
        let cached = cacheFolder.appending(path: "\(installer.sha256)-\(source.lastPathComponent)")
        if FileManager.default.fileExists(atPath: cached.path),
            try FileFingerprint.sha256(of: cached) == installer.sha256
        {
            return cached
        }
        let downloaded = try await https.download(source)
        defer { try? FileManager.default.removeItem(at: downloaded) }
        let actual = try FileFingerprint.sha256(of: downloaded)
        guard actual == installer.sha256 else {
            throw RuntimeError.checksumMismatch(address: installer.address, expected: installer.sha256, actual: actual)
        }
        do {
            try FileManager.default.createDirectory(at: cacheFolder, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: cached.path) {
                try FileManager.default.removeItem(at: cached)
            }
            try FileManager.default.moveItem(at: downloaded, to: cached)
        } catch {
            throw RuntimeError.downloadFailed(address: installer.address, reason: "\(error)")
        }
        return cached
    }
}
