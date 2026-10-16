import CoreModels
import Foundation
import PersistenceKit

public struct LibraryEntry: Codable, Sendable, Equatable, Identifiable {
    public let id: GameID
    public var displayName: String
    public let gameFolder: URL
    public let executableName: String
    public var arguments: [String]
    public var graphicsBackend: GraphicsBackend?
    public var programBackends: [String: GraphicsBackend]?
    public var catalogueProfileID: ProfileID?
    public var runtimeInstallation: URL?
    public var components: [WindowsComponentID]?
    public var steamAppID: Int?
    public var failedBackends: [GraphicsBackend]?
    public var goodRun: GoodRun?

    public var effectiveGraphicsBackend: GraphicsBackend {
        graphicsBackend ?? .dxmt
    }

    public var executable: URL {
        gameFolder.appending(path: executableName)
    }
}

public struct GoodRun: Codable, Sendable, Equatable {
    public let backend: GraphicsBackend
    public let minutes: Int
    public let endedAt: Date
}

struct LibraryDocument: VersionedDocument, Equatable {
    static let schemaVersion = 1
    static let name = "library"

    var entries: [LibraryEntry]
}

public struct AppSettings: VersionedDocument, Equatable {
    public static let schemaVersion = 1
    static let name = "settings"

    public var runtimeSearchFolders: [URL]
    public var preferredRuntime: URL?

    static func defaults(for environment: AppEnvironment) -> AppSettings {
        AppSettings(
            runtimeSearchFolders: [environment.runtimesFolder, environment.homeFolder.appending(path: "Wine")],
            preferredRuntime: nil)
    }
}
