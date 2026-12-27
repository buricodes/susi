import Foundation

public struct TestRecordLoader: Sendable {
    public static let supportedSchemaVersion = 1
    static let maximumFileBytes = 65_536
    static let noteMaximum = 500
    static let textMaximum = 200

    private let root: URL

    public init(root: URL) {
        self.root = root
    }

    public func load(_ relativePath: String) throws -> TestRecord {
        let file = root.appending(path: relativePath)
        guard let data = FileManager.default.contents(atPath: file.path) else {
            throw ProfileValidationError.invalidValue(field: relativePath, reason: "is not an existing test record")
        }
        guard data.count <= Self.maximumFileBytes else {
            throw ProfileValidationError.tooLarge(bytes: data.count)
        }
        let record: TestRecord
        do {
            record = try JSONDecoder().decode(TestRecord.self, from: data)
        } catch let error as ProfileValidationError {
            throw error
        } catch {
            throw ProfileValidationError.invalidValue(
                field: relativePath, reason: "is not a valid test record: \(error)")
        }
        try check(record, at: relativePath)
        return record
    }

    private func check(_ record: TestRecord, at path: String) throws {
        let steps = record.steps.map(\.step)
        let texts = [record.tester, record.performance, record.configuration.source, record.configuration.runtimeBuild]
        let problems: [(Bool, String)] = [
            (record.schemaVersion == Self.supportedSchemaVersion, "has an unsupported schema version"),
            (
                steps.count == TestRecord.Step.allCases.count && Set(steps) == Set(TestRecord.Step.allCases),
                "must list each checklist step exactly once"
            ),
            (record.steps.allSatisfy { $0.notes.count <= Self.noteMaximum }, "has notes over 500 characters"),
            (texts.allSatisfy { !$0.isEmpty && $0.count <= Self.textMaximum }, "has an empty or overlong text field"),
            (record.testedOn.wholeMatch(of: #/\d{4}-\d{2}-\d{2}/#) != nil, "has a date that is not YYYY-MM-DD"),
            (record.configuration.executableSHA256.wholeMatch(of: #/[0-9a-f]{64}/#) != nil, "has a malformed hash"),
        ]
        if let failure = problems.first(where: { !$0.0 }) {
            throw ProfileValidationError.invalidValue(field: path, reason: failure.1)
        }
    }
}
