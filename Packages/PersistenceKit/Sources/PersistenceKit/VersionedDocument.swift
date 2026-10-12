import Foundation

public protocol VersionedDocument: Codable, Sendable {
    static var schemaVersion: Int { get }
    static func upgrade(from version: Int, fileContents: Data) throws -> Self
}

extension VersionedDocument {
    public static func upgrade(from version: Int, fileContents: Data) throws -> Self {
        throw PersistenceError.unsupportedVersion(found: version, supported: schemaVersion)
    }
}
