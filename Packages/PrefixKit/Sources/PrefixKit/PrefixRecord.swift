import CoreModels
import Foundation
import PersistenceKit

public struct PrefixRecord: VersionedDocument, Equatable {
    public static let schemaVersion = 1

    public let id: PrefixID
    public let gameID: GameID
    public let runtimeID: RuntimeID
    public let createdWithRuntimeVersion: String
    public var lastUsedRuntimeVersion: String
    public let createdAt: Date
}

public struct Prefix: Sendable, Equatable {
    public let record: PrefixRecord
    public let wineprefix: URL
}
