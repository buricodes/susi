import CoreModels
import Foundation

public struct LaunchLogDirectory: Sendable, Equatable {
    public static let recordName = "launch"
    static let standardOutputName = "stdout.log"
    static let standardErrorName = "stderr.log"
    static let fileNames = ["\(recordName).json", standardOutputName, standardErrorName]

    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public var standardOutput: URL {
        url.appending(path: Self.standardOutputName)
    }

    public var standardError: URL {
        url.appending(path: Self.standardErrorName)
    }

    public static func gameDirectory(in root: URL, for game: GameID) throws -> URL {
        guard let gameFolder = SafePathComponent(game.rawValue) else {
            throw DiagnosticsError.unsafeDirectoryName(game.rawValue)
        }
        return root.appending(path: gameFolder.value, directoryHint: .isDirectory)
    }

    public static func create(in root: URL, for game: GameID, at date: Date) throws -> LaunchLogDirectory {
        let gameDirectory = try gameDirectory(in: root, for: game)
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
