import CoreModels
import Foundation
import RuntimeKit
import Testing

struct InstallerDownloaderTests {
    private static let host = "downloads.example.com"
    private static let content = Data("installer".utf8)
    private let root: URL

    init() throws {
        root = FileManager.default.temporaryDirectory.appending(path: "RuntimeKitTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    private func downloader(status: Int = 200) -> InstallerDownloader {
        let root = root
        return InstallerDownloader(folder: root.appending(path: "Downloads"), allowedHosts: [Self.host]) { url in
            let file = root.appending(path: "download-\(UUID().uuidString)")
            try Self.content.write(to: file)
            return (
                file,
                HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil) ?? URLResponse()
            )
        }
    }

    @Test func keepsTheInstallerAndReportsItsFingerprint() async throws {
        let download = try await downloader().download("https://\(Self.host)/client/Setup.exe")
        #expect(download.file.lastPathComponent == "Setup.exe")
        #expect(try Data(contentsOf: download.file) == Self.content)
        #expect(download.sha256 == (try FileFingerprint.sha256(of: download.file)))
    }

    @Test func replacesAnOlderDownload() async throws {
        _ = try await downloader().download("https://\(Self.host)/client/Setup.exe")
        let again = try await downloader().download("https://\(Self.host)/client/Setup.exe")
        #expect(try Data(contentsOf: again.file) == Self.content)
    }

    @Test(arguments: ["http://\(host)/Setup.exe", "https://evil.example.org/Setup.exe", "not an address"])
    func refusesAddressesOutsideTheAllowedHosts(address: String) async {
        await #expect(throws: RuntimeError.self) { try await downloader().download(address) }
    }

    @Test func refusesAServerError() async {
        await #expect(throws: RuntimeError.self) {
            try await downloader(status: 503).download("https://\(Self.host)/Setup.exe")
        }
    }
}
