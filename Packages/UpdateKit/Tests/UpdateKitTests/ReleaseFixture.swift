import CoreModels
import CryptoKit
import Foundation
import Testing

@testable import UpdateKit

struct ReleaseFixture {
    static let identifier = "dev.susi.test"

    static func installedVersion() throws -> AppVersion {
        try #require(AppVersion("0.2.1"))
    }

    let folder: URL
    let key = Curve25519.Signing.PrivateKey()

    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "UpdateKitTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    func remove() {
        try? FileManager.default.removeItem(at: folder)
    }

    func document(version: String, sha256: String = String(repeating: "a", count: 64), macOS: Int = 15) -> Data {
        Data(#"{"version":"\#(version)","sha256":"\#(sha256)","minimumMacOS":\#(macOS),"notes":["Faster"]}"#.utf8)
    }

    func source(document: Data, signedBy signer: Curve25519.Signing.PrivateKey? = nil, image: URL? = nil) throws
        -> ReleaseSource
    {
        let signature = try (signer ?? key).signature(for: document).base64EncodedString() + "\n"
        let served = folder.appending(path: "served")
        try FileManager.default.createDirectory(at: served, withIntermediateDirectories: true)
        try document.write(to: served.appending(path: ReleaseSource.documentName))
        try Data(signature.utf8).write(to: served.appending(path: ReleaseSource.signatureName))
        if let image {
            try FileManager.default.copyItem(at: image, to: served.appending(path: ReleaseSource.imageName))
        }
        return ReleaseSource(publicKey: key.publicKey, folder: folder.appending(path: "Downloads")) { url in
            let copy = served.appending(path: UUID().uuidString)
            try FileManager.default.copyItem(at: served.appending(path: url.lastPathComponent), to: copy)
            let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)
            return (copy, response ?? URLResponse())
        }
    }

    func app(in parent: String, version: String, identifier: String = Self.identifier) throws -> URL {
        let app = folder.appending(path: "\(parent)/Susi.app")
        let macOS = app.appending(path: "Contents/MacOS")
        try FileManager.default.createDirectory(at: macOS, withIntermediateDirectories: true)
        try FileManager.default.copyItem(
            at: URL(filePath: "/usr/bin/true"), to: macOS.appending(path: "Susi"))
        let info = [
            "CFBundleExecutable": "Susi", "CFBundleIdentifier": identifier, "CFBundlePackageType": "APPL",
            "CFBundleShortVersionString": version,
        ]
        try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
            .write(to: app.appending(path: "Contents/Info.plist"))
        try run("/usr/bin/codesign", ["--force", "--sign", "-", app.path])
        return app
    }

    func image(of app: URL) throws -> URL {
        let image = folder.appending(path: "\(UUID().uuidString).dmg")
        try run(
            "/usr/bin/hdiutil",
            ["create", "-quiet", "-srcfolder", app.deletingLastPathComponent().path, "-format", "UDZO", image.path])
        return image
    }

    func version(of app: URL) -> String? {
        NSDictionary(contentsOf: app.appending(path: "Contents/Info.plist"))?["CFBundleShortVersionString"] as? String
    }

    private func run(_ tool: String, _ arguments: [String]) throws {
        let process = try Process.run(URL(filePath: tool), arguments: arguments)
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw CocoaError(.executableLoad)
        }
    }
}
