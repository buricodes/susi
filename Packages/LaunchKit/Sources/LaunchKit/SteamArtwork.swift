import Foundation

public enum SteamArtwork {
    public enum Kind: String, Sendable {
        case cover = "library_600x900.jpg"
        case hero = "library_hero.jpg"
        case wide = "header.jpg"
        case logo = "logo.png"
    }

    static let cacheRelativePath = "appcache/librarycache"
    public static let storeHost = "shared.fastly.steamstatic.com"

    public static func storeAddress(_ kind: Kind, appID: Int) -> URL? {
        guard appID > 0 else {
            return nil
        }
        return URL(string: "https://\(storeHost)/store_item_assets/steam/apps/\(appID)/\(kind.rawValue)")
    }

    public static func image(_ kind: Kind, appID: Int, in wineprefix: URL) -> URL? {
        guard appID > 0 else {
            return nil
        }
        let cache = wineprefix.appending(path: SteamClient.clientFolderRelativePath, directoryHint: .isDirectory)
            .appending(path: cacheRelativePath, directoryHint: .isDirectory)
        let folder = cache.appending(path: String(appID), directoryHint: .isDirectory)
        let candidates = [folder] + subfolders(of: folder)
        return candidates.map { $0.appending(path: kind.rawValue) }.first { isRegularFile($0, inside: cache) }
    }

    private static func subfolders(of folder: URL) -> [URL] {
        let entries =
            (try? FileManager.default.contentsOfDirectory(
                at: folder, includingPropertiesForKeys: [.isDirectoryKey], options: .skipsHiddenFiles)) ?? []
        return entries.filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    private static func isRegularFile(_ file: URL, inside cache: URL) -> Bool {
        let resolvedCache = cache.resolvingSymlinksInPath().standardizedFileURL.pathComponents
        let resolvedFile = file.resolvingSymlinksInPath().standardizedFileURL.pathComponents
        guard resolvedFile.count > resolvedCache.count, resolvedFile.starts(with: resolvedCache) else {
            return false
        }
        return (try? file.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true
    }
}
