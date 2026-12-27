import CoreModels
import Foundation

public struct RuntimeRelease: Decodable, Sendable, Equatable, Identifiable {
    public static let catalogueName = "runtimes.json"
    public static let allowedHosts: Set<String> = ["github.com"]
    static let archiveExtension = ".tar.xz"

    public let name: String
    public let wineVersion: String
    public let sha256: String
    public let bytes: Int
    public let address: String?

    public var id: String {
        name
    }

    public var archiveName: String {
        name + Self.archiveExtension
    }

    public init(name: String, wineVersion: String, sha256: String, bytes: Int, address: String? = nil) {
        self.name = name
        self.wineVersion = wineVersion
        self.sha256 = sha256
        self.bytes = bytes
        self.address = address
    }

    public static func catalogue(in folder: URL) -> [RuntimeRelease] {
        guard let data = try? Data(contentsOf: folder.appending(path: catalogueName)),
            let releases = try? JSONDecoder().decode([RuntimeRelease].self, from: data)
        else {
            return []
        }
        return releases.filter(\.isSafe)
    }

    var isSafe: Bool {
        SafePathComponent(name)?.value == name && !name.hasPrefix(".")
            && sha256.wholeMatch(of: #/[0-9a-f]{64}/#) != nil && bytes > 0
            && (address.map { URL(string: $0)?.scheme == "https" } ?? true)
    }
}
