import CoreModels
import Foundation
import ProfileKit
import RuntimeKit

struct SharedSetup: Sendable {
    let entry: LibraryEntry
    let backend: GraphicsBackend
    let programOverrides: [String: GraphicsBackend]
    let components: [WindowsComponentID]
    let executableSHA256: String
    let runtimeVersion: String
    let runtimeBuild: String
    let host: HostInfo
    let testedOn: String
}

enum SetupSharing {
    static let profileFolder = "Profiles/"
    static let fillIn = "Fill in"
    static let readmeName = "README.txt"
    static let readme = """
        A game setup shared from Susi.

        Profiles/ holds a draft profile and test-records/ a draft test record, laid out as in Susi's repository.
        Susi filled in only what it measured. Before sending them, fill in every "Fill in" note in the test record
        and change each step's result to pass or fail for what you saw. A maintainer reviews and reproduces a setup
        before its status changes (docs/TESTING.md). The profile stays untested until then.

        """

    static func files(for setup: SharedSetup) throws -> [String: Data] {
        let id = setup.entry.id.rawValue
        let profile = try json(profile(for: setup))
        _ = try ProfileValidator(supportedRuntimes: [WineRuntime.runtimeID]).validate(profile)
        let record = try json(testRecord(for: setup))
        _ = try JSONDecoder().decode(TestRecord.self, from: record)
        return [
            "\(profileFolder)\(id).json": profile,
            "\(ProfileRules.testRecordFolder)\(id)/\(setup.testedOn).json": record,
            readmeName: Data(readme.utf8),
        ]
    }

    static func profile(for setup: SharedSetup) -> [String: Any] {
        let entry = setup.entry
        var identifiers: [String: Any] = ["executableSHA256": [setup.executableSHA256]]
        identifiers["steamAppId"] = entry.steamAppID
        var graphics: [String: Any] = ["backend": setup.backend.rawValue]
        if !setup.programOverrides.isEmpty {
            graphics["programOverrides"] = setup.programOverrides.mapValues(\.rawValue)
        }
        var profile: [String: Any] = [
            "schemaVersion": ProfileRules.supportedSchemaVersion,
            "profileId": entry.id.rawValue,
            "profileVersion": 1,
            "displayName": entry.displayName,
            "identifiers": identifiers,
            "installation": [
                "method": entry.steamAppID == nil ? "existingFolder" : "steam",
                "executableRelativePath": entry.executableName,
            ],
            "runtime": [
                "runtimeId": WineRuntime.runtimeID.rawValue, "minimumVersion": setup.runtimeVersion,
                "testedVersions": [setup.runtimeVersion],
            ],
            "graphics": graphics,
            "dependencies": setup.components.map(\.rawValue),
            "compatibility": ["status": CompatibilityStatus.untested.rawValue],
        ]
        if !entry.arguments.isEmpty {
            profile["launch"] = ["arguments": entry.arguments]
        }
        return profile
    }

    static func testRecord(for setup: SharedSetup) -> [String: Any] {
        var configuration: [String: Any] = [
            "macModel": setup.host.macModel, "chip": setup.host.chip, "macOSVersion": setup.host.macOSVersion,
            "runtimeId": WineRuntime.runtimeID.rawValue, "runtimeVersion": setup.runtimeVersion,
            "runtimeBuild": setup.runtimeBuild, "graphicsBackend": setup.backend.rawValue,
            "titleVersion": "\(fillIn): the game's version", "source": source(of: setup.entry),
            "executableSHA256": setup.executableSHA256,
        ]
        if !setup.programOverrides.isEmpty {
            configuration["programOverrides"] = setup.programOverrides.mapValues(\.rawValue)
        }
        return [
            "schemaVersion": ProfileRules.supportedSchemaVersion, "profileId": setup.entry.id.rawValue,
            "profileVersion": 1, "testedOn": setup.testedOn, "tester": "\(fillIn): your name or handle",
            "configuration": configuration, "steps": steps(for: setup.entry),
            "performance": "\(fillIn): frame rate, resolution and quality settings",
        ]
    }

    private static func steps(for entry: LibraryEntry) -> [[String: String]] {
        TestRecord.Step.allCases.map { step in
            switch step {
            case .configuration:
                ["step": step.rawValue, "result": "pass", "notes": "Recorded above by Susi."]
            case .launch where entry.goodRun != nil:
                ["step": step.rawValue, "result": "pass", "notes": goodRunNote(entry.goodRun)]
            default:
                ["step": step.rawValue, "result": "notRun", "notes": "\(fillIn): what you did and saw."]
            }
        }
    }

    static func goodRunNote(_ run: GoodRun?) -> String {
        guard let run else {
            return ""
        }
        return "Susi saw it run for \(run.minutes) minutes on \(run.backend.rawValue) without freezing or crashing."
    }

    static func versionNumber(in text: String) -> String {
        text.firstMatch(of: #/\d+(\.\d+){0,3}/#).map { String($0.output.0) } ?? text
    }

    private static func source(of entry: LibraryEntry) -> String {
        entry.steamAppID.map { "Steam, app \($0)" } ?? "\(fillIn): where the game came from"
    }

    private static func json(_ object: [String: Any]) throws -> Data {
        try JSONSerialization.data(
            withJSONObject: object, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
    }
}
