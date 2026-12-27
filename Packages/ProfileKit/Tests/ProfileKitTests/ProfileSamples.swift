import CoreModels
import Foundation
import ProfileKit

enum ProfileSamples {
    static let validator = ProfileValidator(supportedRuntimes: [RuntimeID("wine")])

    static func valid() -> [String: Any] {
        [
            "schemaVersion": 1,
            "profileId": "example-game",
            "profileVersion": 3,
            "displayName": "Example Game",
            "identifiers": ["steamAppId": 123_456, "executableSHA256": [String(repeating: "a", count: 64)]],
            "installation": [
                "method": "steam",
                "executableRelativePath": "ExampleGame/Binaries/Win64/ExampleGame.exe",
                "workingDirectoryRelativePath": "ExampleGame/Binaries/Win64",
            ],
            "runtime": ["runtimeId": "wine", "minimumVersion": "11.0", "testedVersions": ["11.0"]],
            "graphics": ["backend": "dxmt"],
            "dependencies": [String](),
            "launch": [
                "arguments": ["-windowed"], "environment": ["WINEESYNC": "1"], "dllOverrides": ["d3d11": "builtin"],
            ],
            "compatibility": [
                "status": "partiallyWorking",
                "testedConfigurations": [
                    [
                        "macModel": "Mac17,2", "chip": "M5", "macOSVersion": "26.5.1", "runtimeVersion": "11.0",
                        "testedOn": "2026-10-12", "testRecord": "test-records/example-game/2026-10-12.json",
                    ]
                ],
                "knownIssues": [["summary": "Cutscenes play without audio", "severity": "minor"]],
                "workarounds": [String](),
            ],
        ]
    }

    static let recordPath = "test-records/example-game/2026-10-12.json"

    static func record(passing passed: Set<String> = Set(TestRecord.Step.allCases.map(\.rawValue))) -> [String: Any] {
        [
            "schemaVersion": 1,
            "profileId": "example-game",
            "profileVersion": 3,
            "testedOn": "2026-10-12",
            "tester": "maintainer",
            "configuration": [
                "macModel": "Mac17,2", "chip": "M5", "macOSVersion": "26.5.1", "runtimeId": "wine",
                "runtimeVersion": "11.0", "runtimeBuild": "test build", "graphicsBackend": "dxmt",
                "titleVersion": "1.0", "source": "developer's site",
                "executableSHA256": String(repeating: "a", count: 64),
            ],
            "steps": TestRecord.Step.allCases.map { step in
                ["step": step.rawValue, "result": passed.contains(step.rawValue) ? "pass" : "notRun", "notes": ""]
            },
            "performance": "smooth",
        ]
    }

    static func setting(_ value: Any?, at path: [String], in object: [String: Any] = valid()) -> [String: Any] {
        var copy = object
        guard let key = path.first else {
            return copy
        }
        if path.count == 1 {
            copy[key] = value
        } else {
            copy[key] = setting(value, at: Array(path.dropFirst()), in: copy[key] as? [String: Any] ?? [:])
        }
        return copy
    }

    static func validate(_ object: Any) throws -> ValidatedProfile {
        try validator.validate(JSONSerialization.data(withJSONObject: object))
    }
}
