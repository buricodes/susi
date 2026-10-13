import CoreModels
import Foundation

public struct ProfileValidator: Sendable {
    private struct SchemaVersionHeader: Decodable {
        let schemaVersion: Int
    }

    private let supportedRuntimes: Set<RuntimeID>
    private let testRecords: TestRecordLoader?

    public init(supportedRuntimes: Set<RuntimeID>, testRecords: TestRecordLoader? = nil) {
        self.supportedRuntimes = supportedRuntimes
        self.testRecords = testRecords
    }

    public func validate(_ data: Data) throws -> ValidatedProfile {
        guard data.count <= ProfileRules.maximumFileBytes else {
            throw ProfileValidationError.tooLarge(bytes: data.count)
        }
        let version = try decode(SchemaVersionHeader.self, from: data).schemaVersion
        guard version == ProfileRules.supportedSchemaVersion else {
            throw ProfileValidationError.unsupportedSchemaVersion(version)
        }
        let document = try decode(ProfileDocument.self, from: data)
        try ProfileChecks(document: document, supportedRuntimes: supportedRuntimes, testRecords: testRecords).run()
        return ValidatedProfile(document: document)
    }

    private func decode<Value: Decodable>(_ type: Value.Type, from data: Data) throws -> Value {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch let error as ProfileValidationError {
            throw error
        } catch let error as DecodingError {
            throw Self.translate(error)
        } catch {
            throw ProfileValidationError.notJSON(reason: "\(error)")
        }
    }

    private static func translate(_ error: DecodingError) -> ProfileValidationError {
        switch error {
        case .keyNotFound(let key, let context):
            return .missingField(FieldPath.describe(context.codingPath + [key]))
        case .typeMismatch(_, let context), .valueNotFound(_, let context):
            return .invalidValue(field: FieldPath.describe(context.codingPath), reason: "has the wrong type")
        case .dataCorrupted(let context) where context.codingPath.isEmpty:
            return .notJSON(reason: context.debugDescription)
        case .dataCorrupted(let context):
            return .invalidValue(
                field: FieldPath.describe(context.codingPath), reason: "has a value that is not allowed")
        @unknown default:
            return .notJSON(reason: "\(error)")
        }
    }
}
