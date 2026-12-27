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

extension LaunchRecord {
    public static func latestStart(in gameLogs: URL) -> Date? {
        let launches =
            (try? FileManager.default.contentsOfDirectory(at: gameLogs, includingPropertiesForKeys: nil)) ?? []
        for launch in launches.sorted(by: { $0.lastPathComponent > $1.lastPathComponent }) {
            if let record = try? JSONDocumentStore(directory: launch).load(LaunchRecord.self, named: documentName) {
                return record.startedAt
            }
        }
        return nil
    }
}
