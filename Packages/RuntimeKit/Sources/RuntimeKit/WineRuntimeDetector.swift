import Foundation

public struct WineRuntimeDetector: Sendable {
    private static let bundledWinePath = "Contents/Resources/wine"

    private let searchFolders: [URL]

    public init(searchFolders: [URL]) {
        self.searchFolders = searchFolders
    }

    public func installations() -> [URL] {
        let candidates = searchFolders.flatMap { [$0] + Self.children(of: $0) }
            .flatMap { [$0, $0.appending(path: Self.bundledWinePath)] }
        return Array(Set(candidates.map(\.standardizedFileURL).filter(Self.isWineInstallation)))
            .sorted { $0.path < $1.path }
    }

    static func isWineInstallation(_ folder: URL) -> Bool {
        ["bin/wine", "bin/wineserver"].allSatisfy {
            FileManager.default.isExecutableFile(atPath: folder.appending(path: $0).path)
        }
    }

    private static func children(of folder: URL) -> [URL] {
        let contents = try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
        return contents ?? []
    }
}
