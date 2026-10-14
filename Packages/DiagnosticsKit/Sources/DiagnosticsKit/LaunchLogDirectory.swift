import CoreModels
import Foundation

public struct LaunchLogDirectory: Sendable, Equatable {
    public let url: URL

    public var standardOutput: URL {
        url.appending(path: "stdout.log")
    }

    public var standardError: URL {
        url.appending(path: "stderr.log")
    }

    public static func create(in root: URL, for game: GameID, at date: Date) throws -> LaunchLogDirectory {
        guard let gameFolder = SafePathComponent(game.rawValue) else {
            throw DiagnosticsError.unsafeDirectoryName(game.rawValue)
        }
        let gameDirectory = root.appending(path: gameFolder.value, directoryHint: .isDirectory)
        let launchDirectory = gameDirectory.appending(
            path: TimestampFolderName.make(for: date), directoryHint: .isDirectory)
        do {
            try FileManager.default.createDirectory(at: gameDirectory, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: launchDirectory, withIntermediateDirectories: false)
        } catch {
            throw DiagnosticsError.logDirectoryUnavailable(path: launchDirectory.path, reason: "\(error)")
        }
        return LaunchLogDirectory(url: launchDirectory)
    }

}
