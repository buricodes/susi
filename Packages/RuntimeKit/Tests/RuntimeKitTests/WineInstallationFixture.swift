import Foundation

final class WineInstallationFixture {
    static let thinX86Header: [UInt8] = [0xCF, 0xFA, 0xED, 0xFE, 0x07, 0x00, 0x00, 0x01]

    let root: URL
    let installation: URL

    init(binaries: [String] = ["wine", "wineserver"], layout: String = "wine-11.0") throws {
        root = FileManager.default.temporaryDirectory.appending(path: "RuntimeKitTests-\(UUID().uuidString)")
        installation = root.appending(path: layout)
        let bin = installation.appending(path: "bin")
        try FileManager.default.createDirectory(at: bin, withIntermediateDirectories: true)
        for name in binaries {
            let file = bin.appending(path: name)
            try Data(Self.thinX86Header).write(to: file)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
        }
    }

    deinit {
        try? FileManager.default.removeItem(at: root)
    }
}
