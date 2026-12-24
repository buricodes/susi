import CoreModels
import Foundation
import ProfileKit

public struct EpicGame: Sendable, Equatable, Identifiable {
    public let appName: String
    public let namespace: String
    public let catalogItemID: String
    public let title: String
    public let cover: URL?
    public let banner: URL?
    public let summary: String?
    public let developer: String?
    public let isInstalled: Bool
    public let installFolder: URL?

    public var id: String { appName }

    public var gameID: GameID {
        GameID("epic-app-\(appName)")
    }

    public init(
        appName: String, namespace: String, catalogItemID: String, title: String, cover: URL?, banner: URL? = nil,
        summary: String? = nil, developer: String? = nil, isInstalled: Bool, installFolder: URL? = nil
    ) {
        self.appName = appName
        self.namespace = namespace
        self.catalogItemID = catalogItemID
        self.title = title
        self.cover = cover
        self.banner = banner
        self.summary = summary
        self.developer = developer
        self.isInstalled = isInstalled
        self.installFolder = installFolder
    }

    public var launchAddress: String {
        address(action: "launch&silent=true")
    }

    public var installAddress: String {
        address(action: "install")
    }

    private func address(action: String) -> String {
        "\(EpicLibrary.launcherScheme)://apps/\(namespace)%3A\(catalogItemID)%3A\(appName)?action=\(action)"
    }
}

public enum EpicLibrary {
    static let maximumFileBytes = 32 * 1_048_576
    static let catalogRelativePath = "drive_c/ProgramData/Epic/EpicGamesLauncher/Data/Catalog/catcache.bin"
    static let installedRelativePath = "drive_c/ProgramData/Epic/UnrealEngineLauncher/LauncherInstalled.dat"
    static let manifestsRelativePath = "drive_c/ProgramData/Epic/EpicGamesLauncher/Data/Manifests"
    static let manifestExtension = "item"
    static let launcherScheme = "com.epicgames.launcher"
    static let gamesCategory = "games"
    static let windowsPlatform = "Windows"
    static let tallCover = "DieselGameBoxTall"
    static let wideBanner = "DieselGameBox"
    public static let artworkHost = "cdn1.epicgames.com"
    static let backgroundRelativePaths = [
        "drive_c/Program Files/Epic Games/Launcher", "drive_c/Program Files (x86)/Epic Games",
    ]

    public static func backgroundFolders(in wineprefix: URL) -> [URL] {
        backgroundRelativePaths.map { wineprefix.appending(path: $0, directoryHint: .isDirectory) }
    }

    public static func resized(_ artwork: URL, width: Int, height: Int) -> URL {
        artwork.appending(queryItems: [
            URLQueryItem(name: "w", value: String(width)), URLQueryItem(name: "h", value: String(height)),
            URLQueryItem(name: "resize", value: "1"),
        ])
    }

    private struct CatalogItem: Decodable {
        struct Category: Decodable {
            let path: String?
        }

        struct Image: Decodable {
            let type: String?
            let url: String?
        }

        struct Release: Decodable {
            let appId: String?
            let platform: [String]?
        }

        struct MainGame: Decodable {
            let id: String?
        }

        let id: String?
        let namespace: String?
        let title: String?
        let description: String?
        let developer: String?
        let categories: [Category]?
        let keyImages: [Image]?
        let releaseInfo: [Release]?
        let mainGameItem: MainGame?
    }

    private struct InstalledApp: Decodable {
        let appName: String?
        let installLocation: String?

        private enum CodingKeys: String, CodingKey {
            case appName = "AppName"
            case installLocation = "InstallLocation"
        }
    }

    private struct Manifest: Decodable {
        let appName: String?
        let installLocation: String?
        let launchExecutable: String?
        let isIncomplete: Bool

        private enum CodingKeys: String, CodingKey {
            case appName = "AppName"
            case installLocation = "InstallLocation"
            case launchExecutable = "LaunchExecutable"
            case isIncomplete = "bIsIncompleteInstall"
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            appName = try container.decodeIfPresent(String.self, forKey: .appName)
            installLocation = try container.decodeIfPresent(String.self, forKey: .installLocation)
            launchExecutable = try container.decodeIfPresent(String.self, forKey: .launchExecutable)
            isIncomplete = try container.decodeIfPresent(Bool.self, forKey: .isIncomplete) ?? false
        }
    }

    private struct Installed: Decodable {
        let installationList: [InstalledApp]?

        private enum CodingKeys: String, CodingKey {
            case installationList = "InstallationList"
        }
    }

    public static func games(in wineprefix: URL) -> [EpicGame] {
        guard let catalog = read(wineprefix.appending(path: catalogRelativePath)),
            let decoded = Data(base64Encoded: catalog, options: .ignoreUnknownCharacters),
            let items = try? JSONDecoder().decode([CatalogItem].self, from: decoded)
        else {
            return []
        }
        let installed = installedApps(in: wineprefix)
        var seen: Set<String> = []
        return items.compactMap { game(from: $0, installed: installed) }
            .filter { seen.insert($0.appName).inserted }
            .sorted { ($0.title.localizedLowercase, $0.appName) < ($1.title.localizedLowercase, $1.appName) }
    }

    private static func game(from item: CatalogItem, installed: [String: URL?]) -> EpicGame? {
        guard item.categories?.contains(where: { $0.path == gamesCategory }) == true,
            item.mainGameItem?.id?.isEmpty ?? true,
            let release = item.releaseInfo?.first(where: { $0.platform?.contains(windowsPlatform) == true }),
            let appName = release.appId.flatMap(identifier), let namespace = item.namespace.flatMap(identifier),
            let itemID = item.id.flatMap(identifier), let title = item.title.map(EpicText.title).flatMap(displayName)
        else {
            return nil
        }
        return EpicGame(
            appName: appName, namespace: namespace, catalogItemID: itemID, title: title,
            cover: artwork(tallCover, of: item), banner: artwork(wideBanner, of: item),
            summary: item.description.map(EpicText.summary).flatMap(SteamGameDetails.plainText).flatMap {
                $0 == title ? nil : $0
            },
            developer: item.developer.flatMap(displayName),
            isInstalled: installed.keys.contains(appName), installFolder: installed[appName].flatMap { $0 })
    }

    private static func installedApps(in wineprefix: URL) -> [String: URL?] {
        let listed =
            read(wineprefix.appending(path: installedRelativePath))
            .flatMap { try? JSONDecoder().decode(Installed.self, from: $0) }?
            .installationList ?? []
        var apps: [String: URL?] = [:]
        for app in listed {
            if let appName = app.appName.flatMap(identifier) {
                apps[appName] = app.installLocation.flatMap { WindowsPath.url(for: $0, in: wineprefix) }
            }
        }
        for (appName, folder) in completeManifests(in: wineprefix) where apps[appName].flatMap({ $0 }) == nil {
            apps[appName] = folder
        }
        return apps
    }

    private static func completeManifests(in wineprefix: URL) -> [(String, URL)] {
        let folder = wineprefix.appending(path: manifestsRelativePath, directoryHint: .isDirectory)
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == manifestExtension }.compactMap { file in
            guard let data = read(file), let manifest = try? JSONDecoder().decode(Manifest.self, from: data),
                !manifest.isIncomplete, let appName = manifest.appName.flatMap(identifier),
                let location = manifest.installLocation.flatMap({ WindowsPath.url(for: $0, in: wineprefix) }),
                let program = manifest.launchExecutable, !program.isEmpty, !program.contains("..")
            else {
                return nil
            }
            let executable = location.appending(path: program.replacingOccurrences(of: "\\", with: "/"))
            return FileManager.default.fileExists(atPath: executable.path) ? (appName, location) : nil
        }
    }

    private static func identifier(_ value: String) -> String? {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        guard !value.isEmpty, value.count <= 64, value.unicodeScalars.allSatisfy(allowed.contains) else {
            return nil
        }
        return value
    }

    private static func displayName(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) })
        else {
            return nil
        }
        return String(trimmed.prefix(ProfileRules.displayNameMaximum))
    }

    private static func artwork(_ type: String, of item: CatalogItem) -> URL? {
        item.keyImages?.first { $0.type == type }?.url.flatMap(artworkAddress)
    }

    private static func artworkAddress(_ address: String) -> URL? {
        guard let url = URL(string: address), url.scheme == "https", url.host() == artworkHost else {
            return nil
        }
        return url
    }

    private static func read(_ file: URL) -> Data? {
        guard let size = (try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize, size <= maximumFileBytes else {
            return nil
        }
        return try? Data(contentsOf: file)
    }
}
