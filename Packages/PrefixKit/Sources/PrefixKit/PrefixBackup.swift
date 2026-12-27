import Foundation
import PersistenceKit

public struct PrefixBackup: Sendable, Equatable, Identifiable {
    public let id: String
    public let createdAt: Date
}

struct PrefixBackupRecord: VersionedDocument {
    static let schemaVersion = 1

    let createdAt: Date
}
