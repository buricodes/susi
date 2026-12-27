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
    var programKind: ProgramKind?

    public var kind: ProgramKind {
        programKind ?? .game
    }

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
    public var hasSeenWelcome: Bool
    public var performanceOverlayGames: [GameID]
    public var hidesPopularGames: Bool
    public var dlssGames: [GameID]

    private enum CodingKeys: String, CodingKey {
        case runtimeSearchFolders, preferredRuntime, hasSeenWelcome, performanceOverlayGames, hidesPopularGames
        case dlssGames
    }

    init(runtimeSearchFolders: [URL], preferredRuntime: URL?, hasSeenWelcome: Bool = false) {
        self.runtimeSearchFolders = runtimeSearchFolders
        self.preferredRuntime = preferredRuntime
        self.hasSeenWelcome = hasSeenWelcome
        performanceOverlayGames = []
        hidesPopularGames = false
        dlssGames = []
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        runtimeSearchFolders = try container.decode([URL].self, forKey: .runtimeSearchFolders)
        preferredRuntime = try container.decodeIfPresent(URL.self, forKey: .preferredRuntime)
        hasSeenWelcome = try container.decodeIfPresent(Bool.self, forKey: .hasSeenWelcome) ?? false
        performanceOverlayGames = try container.decodeIfPresent([GameID].self, forKey: .performanceOverlayGames) ?? []
        hidesPopularGames = try container.decodeIfPresent(Bool.self, forKey: .hidesPopularGames) ?? false
        dlssGames = try container.decodeIfPresent([GameID].self, forKey: .dlssGames) ?? []
    }

    static func defaults(for environment: AppEnvironment) -> AppSettings {
        AppSettings(
            runtimeSearchFolders: [environment.runtimesFolder, environment.homeFolder.appending(path: "Wine")],
            preferredRuntime: nil)
    }
}
