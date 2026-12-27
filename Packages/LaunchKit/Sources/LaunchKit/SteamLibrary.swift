import CoreModels
import Foundation
import ProfileKit

public struct SteamGame: Sendable, Equatable {
    public let appID: Int
    public let name: String
    public let installFolder: URL
    public let programRelativePath: String

    public init(appID: Int, name: String, installFolder: URL, programRelativePath: String) {
        self.appID = appID
        self.name = name
        self.installFolder = installFolder
        self.programRelativePath = programRelativePath
    }
}

public struct OwnedSteamGame: Sendable, Equatable, Identifiable {
    public let appID: Int
    public let name: String
    public var facts: SteamStoreFacts

    public var id: Int { appID }

    public init(appID: Int, name: String, facts: SteamStoreFacts = SteamStoreFacts()) {
        self.appID = appID
        self.name = name
        self.facts = facts
    }
}

public enum SteamLibrary {
    static let maximumFileBytes = 1_048_576
    static let libraryFoldersRelativePath = "steamapps/libraryfolders.vdf"
    static let manifestPrefix = "appmanifest_"
    static let manifestExtension = "acf"
    static let gamesFolderRelativePath = "steamapps/common"
    static let gameType = "game"

    public static func installedGames(in wineprefix: URL) -> [SteamGame] {
        libraryFolders(in: wineprefix).flatMap(games(in:)).sorted { ($0.name, $0.appID) < ($1.name, $1.appID) }
    }

    public static func ownedGames(in wineprefix: URL) -> [OwnedSteamGame] {
        let client = wineprefix.appending(path: SteamClient.clientFolderRelativePath, directoryHint: .isDirectory)
        guard let info = SteamAppInfo.load(fromClient: client) else {
            return []
        }
        let cache = client.appending(path: SteamArtwork.cacheRelativePath, directoryHint: .isDirectory)
        let folders = (try? FileManager.default.contentsOfDirectory(atPath: cache.path)) ?? []
        return Set(folders.compactMap(Int.init)).compactMap { appID -> OwnedSteamGame? in
            guard !SteamClient.toolAppIDs.contains(appID), let app = info.apps[appID],
                app.type.caseInsensitiveCompare(gameType) == .orderedSame, let name = displayName(app.name)
            else {
                return nil
            }
            return OwnedSteamGame(appID: appID, name: name, facts: app.facts)
        }
        .sorted { ($0.name.localizedLowercase, $0.appID) < ($1.name.localizedLowercase, $1.appID) }
    }

    static func libraryFolders(in wineprefix: URL) -> [URL] {
        let client = wineprefix.appending(path: SteamClient.clientFolderRelativePath, directoryHint: .isDirectory)
        let listed =
            keyValues(at: client.appending(path: libraryFoldersRelativePath))?
            .section("libraryfolders")?.sections
            .compactMap { $0.text("path").flatMap { WindowsPath.url(for: $0, in: wineprefix) } } ?? []
        var seen: Set<String> = []
        return ([client] + listed).filter { seen.insert($0.standardizedFileURL.path).inserted }
    }

    static func manifestAppIDs(in wineprefix: URL) -> Set<Int> {
        Set(
            libraryFolders(in: wineprefix).flatMap(manifests(in:)).compactMap {
                Int($0.deletingPathExtension().lastPathComponent.dropFirst(manifestPrefix.count))
            })
    }

    private static func games(in library: URL) -> [SteamGame] {
        manifests(in: library).compactMap { game(fromManifest: $0, in: library) }
    }

    private static func manifests(in library: URL) -> [URL] {
        let steamapps = library.appending(path: "steamapps", directoryHint: .isDirectory)
        let files = (try? FileManager.default.contentsOfDirectory(at: steamapps, includingPropertiesForKeys: nil)) ?? []
        return files.filter(isManifest)
    }

    private static func isManifest(_ file: URL) -> Bool {
        file.lastPathComponent.hasPrefix(manifestPrefix) && file.pathExtension == manifestExtension
    }

    private static func game(fromManifest manifest: URL, in library: URL) -> SteamGame? {
        guard let state = keyValues(at: manifest)?.section("AppState"),
            let appID = state.text("appid").flatMap(Int.init), appID > 0, !SteamClient.toolAppIDs.contains(appID),
            let name = state.text("name").flatMap(displayName),
            let folderName = state.text("installdir").flatMap(SafePathComponent.init),
            let installFolder = gameFolder(named: folderName, in: library),
            let program = mainProgramPath(in: installFolder)
        else {
            return nil
        }
        return SteamGame(appID: appID, name: name, installFolder: installFolder, programRelativePath: program)
    }

    private static func gameFolder(named name: SafePathComponent, in library: URL) -> URL? {
        let games = library.appending(path: gamesFolderRelativePath, directoryHint: .isDirectory)
        let folder = games.appending(path: name.value, directoryHint: .isDirectory)
        let resolvedGames = games.resolvingSymlinksInPath().standardizedFileURL.pathComponents
        let resolvedFolder = folder.resolvingSymlinksInPath().standardizedFileURL.pathComponents
        guard resolvedFolder.count == resolvedGames.count + 1, resolvedFolder.starts(with: resolvedGames) else {
            return nil
        }
        return folder
    }

    private static func mainProgramPath(in folder: URL) -> String? {
        let resolvedFolder = folder.resolvingSymlinksInPath().standardizedFileURL.pathComponents
        guard let program = InstalledProgramFinder.mainProgram(in: folder) else {
            return nil
        }
        let resolvedProgram = program.resolvingSymlinksInPath().standardizedFileURL.pathComponents
        guard resolvedProgram.count > resolvedFolder.count, resolvedProgram.starts(with: resolvedFolder) else {
            return nil
        }
        return resolvedProgram.dropFirst(resolvedFolder.count).joined(separator: "/")
    }

    private static func displayName(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) })
        else {
            return nil
        }
        return String(trimmed.prefix(ProfileRules.displayNameMaximum))
    }

    private static func keyValues(at file: URL) -> SteamKeyValues? {
        guard let size = (try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize, size <= maximumFileBytes,
            let text = try? String(contentsOf: file, encoding: .utf8)
        else {
            return nil
        }
        return SteamKeyValues.parse(text)
    }
}
