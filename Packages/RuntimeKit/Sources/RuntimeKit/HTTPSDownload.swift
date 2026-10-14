import Foundation

public struct HTTPSDownload: Sendable {
    let allowedHosts: Set<String>
    let fetch: @Sendable (URL) async throws -> (URL, URLResponse)

    func checkedSource(_ address: String) throws -> URL {
        guard let url = URL(string: address), url.scheme == "https", let host = url.host(),
            allowedHosts.contains(host)
        else {
            throw RuntimeError.downloadFailed(address: address, reason: "not an allowed HTTPS address")
        }
        return url
    }

    func download(_ source: URL) async throws -> URL {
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

    public static func sessionDownload(_ url: URL) async throws -> (URL, URLResponse) {
        try await URLSession.shared.download(from: url)
    }
}
