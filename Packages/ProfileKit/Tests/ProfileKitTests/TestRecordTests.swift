import CoreModels
import Foundation
import ProfileKit
import Testing

struct TestRecordTests {
    private let root: URL

    init() throws {
        root = FileManager.default.temporaryDirectory.appending(path: "TestRecordTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(
            at: root.appending(path: "test-records/example-game"), withIntermediateDirectories: true)
    }

    private func write(_ record: Any, to path: String = ProfileSamples.recordPath) throws {
        try JSONSerialization.data(withJSONObject: record).write(to: root.appending(path: path))
    }

    private func validate(_ profile: [String: Any]) throws -> ValidatedProfile {
        let validator = ProfileValidator(
            supportedRuntimes: [RuntimeID("wine")], testRecords: TestRecordLoader(root: root))
        return try validator.validate(JSONSerialization.data(withJSONObject: profile))
    }

    private func status(_ status: String) -> [String: Any] {
        ProfileSamples.setting(status, at: ["compatibility", "status"])
    }

    @Test func loadsAValidRecord() throws {
        try write(ProfileSamples.record())
        let record = try TestRecordLoader(root: root).load(ProfileSamples.recordPath)
        #expect(record.allStepsPassed)
        #expect(record.configuration.graphicsBackend == .dxmt)
    }

    @Test func rejectsMissingRecords() {
        #expect(throws: ProfileValidationError.self) {
            try TestRecordLoader(root: root).load(ProfileSamples.recordPath)
        }
    }

    @Test(arguments: [
        (["extra"], "x"), (["configuration", "extra"], "x"), (["configuration", "executableSHA256"], "not a hash"),
        (["testedOn"], "12 October"), (["tester"], ""), (["performance"], String(repeating: "x", count: 201)),
    ])
    func rejectsMalformedRecords(path: [String], value: String) throws {
        try write(ProfileSamples.setting(value, at: path, in: ProfileSamples.record()))
        #expect(throws: ProfileValidationError.self) {
            try TestRecordLoader(root: root).load(ProfileSamples.recordPath)
        }
    }

    @Test func rejectsOtherRecordSchemaVersions() throws {
        try write(ProfileSamples.setting(2, at: ["schemaVersion"], in: ProfileSamples.record()))
        #expect(throws: ProfileValidationError.self) {
            try TestRecordLoader(root: root).load(ProfileSamples.recordPath)
        }
    }

    @Test func rejectsRecordsWithAMissingStep() throws {
        var record = ProfileSamples.record()
        record["steps"] = Array((record["steps"] as? [Any] ?? []).dropLast())
        try write(record)
        #expect(throws: ProfileValidationError.self) {
            try TestRecordLoader(root: root).load(ProfileSamples.recordPath)
        }
    }

    @Test func acceptsVerifiedWhenEveryStepPassed() throws {
        try write(ProfileSamples.record())
        #expect(try validate(status("verified")).document.compatibility.status == .verified)
    }

    @Test func rejectsVerifiedWhenAStepWasNotRun() throws {
        try write(ProfileSamples.record(passing: ["launch", "play"]))
        #expect(throws: ProfileValidationError.self) { try validate(status("verified")) }
        #expect(try validate(status("partiallyWorking")).document.compatibility.status == .partiallyWorking)
    }

    @Test func rejectsPartiallyWorkingWhenPlayDidNotPass() throws {
        try write(ProfileSamples.record(passing: ["launch"]))
        #expect(throws: ProfileValidationError.self) { try validate(status("partiallyWorking")) }
    }

    @Test(arguments: [
        (["profileId"], "other-game"), (["configuration", "chip"], "M4"),
        (["configuration", "graphicsBackend"], "wined3d"),
        (["configuration", "executableSHA256"], String(repeating: "b", count: 64)), (["testedOn"], "2026-10-11"),
    ])
    func rejectsRecordsThatDoNotMatchTheProfile(path: [String], value: String) throws {
        try write(ProfileSamples.setting(value, at: path, in: ProfileSamples.record()))
        #expect(throws: ProfileValidationError.self) { try validate(status("partiallyWorking")) }
    }

    @Test func rejectsRecordsOutsideTheProfilesFolder() throws {
        let path = "test-records/other-game/2026-10-12.json"
        #expect(throws: ProfileValidationError.self) {
            try ProfileSamples.validate(
                ProfileSamples.setting(
                    [
                        [
                            "macModel": "Mac17,2", "chip": "M5", "macOSVersion": "26.5.1", "runtimeVersion": "11.0",
                            "testedOn": "2026-10-12", "testRecord": path,
                        ]
                    ], at: ["compatibility", "testedConfigurations"]))
        }
    }
}
