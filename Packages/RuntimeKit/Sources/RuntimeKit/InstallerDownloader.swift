import CoreModels
import Foundation

public struct InstallerDownloader: Sendable {
    public struct Download: Sendable, Equatable {
        public let file: URL
        public let sha256: String
    }

    private let folder: URL
    private let https: HTTPSDownload

    public init(
        folder: URL, allowedHosts: Set<String>,
        fetch: @escaping @Sendable (URL) async throws -> (URL, URLResponse) = HTTPSDownload.sessionDownload
    ) {
        self.folder = folder
        self.https = HTTPSDownload(allowedHosts: allowedHosts, fetch: fetch)
    }

    public func download(_ address: String) async throws -> Download {
        let source = try https.checkedSource(address)
        let downloaded = try await https.download(source)
        defer { try? FileManager.default.removeItem(at: downloaded) }
        let target = folder.appending(path: source.lastPathComponent)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: target.path) {
                try FileManager.default.removeItem(at: target)
            }
            try FileManager.default.moveItem(at: downloaded, to: target)
            return Download(file: target, sha256: try FileFingerprint.sha256(of: target))
        } catch {
            throw RuntimeError.downloadFailed(address: address, reason: "\(error)")
        }
    }
}
