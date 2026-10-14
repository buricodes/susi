import CoreModels
import DiagnosticsKit
import Foundation
import PersistenceKit

public struct LaunchRecord: VersionedDocument, Equatable {
    public static let schemaVersion = 1
    static let documentName = LaunchLogDirectory.recordName

    public let gameID: GameID
    public let profileID: ProfileID
    public let profileVersion: Int
    public let runtimeID: RuntimeID
    public let runtimeVersion: String
    public let executable: String
    public let arguments: [String]
    public let environment: [String: String]
    public let startedAt: Date
    public var endedAt: Date?
    public var outcome: LaunchOutcome?
}
