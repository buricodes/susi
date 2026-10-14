import CoreModels
import Foundation

public protocol ComponentSource: Sendable {
    func file(for installer: WindowsComponent.Installer) async throws -> URL
}

public struct VerifiedDownloader: ComponentSource {
    private let cacheFolder: URL
    private let fetch: @Sendable (URL) async throws -> (URL, URLResponse)

    public init(
        cacheFolder: URL,
        fetch: @escaping @Sendable (URL) async throws -> (URL, URLResponse) = {
            try await URLSession.shared.download(from: $0)
        }
    ) {
        self.cacheFolder = cacheFolder
        self.fetch = fetch
    }

    public func file(for installer: WindowsComponent.Installer) async throws -> URL {
        let source = try Self.checkedSource(installer.address)
        let cached = cacheFolder.appending(path: "\(installer.sha256)-\(source.lastPathComponent)")
        if FileManager.default.fileExists(atPath: cached.path),
            try FileFingerprint.sha256(of: cached) == installer.sha256
        {
            return cached
        }
        let downloaded = try await download(source)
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

    static func checkedSource(_ address: String) throws -> URL {
        guard let url = URL(string: address), url.scheme == "https", url.host() == WindowsComponent.allowedHost else {
            throw RuntimeError.downloadFailed(address: address, reason: "not an allowed HTTPS address")
        }
        return url
    }

    private func download(_ source: URL) async throws -> URL {
        let file: URL
        let response: URLResponse
        do {
            (file, response) = try await fetch(source)
        } catch {
            throw RuntimeError.downloadFailed(address: source.absoluteString, reason: "\(error)")
        }
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            try? FileManager.default.removeItem(at: file)
            throw RuntimeError.downloadFailed(address: source.absoluteString, reason: "server answered \(response)")
        }
        return file
    }
}
