import CoreModels

extension ProfileDocument {
    public struct Compatibility: Decodable, Sendable, Equatable {
        public let status: CompatibilityStatus
        public let testedConfigurations: [TestedConfiguration]?
        public let knownIssues: [KnownIssue]?
        public let workarounds: [String]?

        private enum CodingKeys: String, CodingKey, CaseIterable {
            case status, testedConfigurations, knownIssues, workarounds
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(strictlyKeyedBy: CodingKeys.self)
            status = try container.decode(CompatibilityStatus.self, forKey: .status)
            testedConfigurations = try container.decodeIfPresent(
                [TestedConfiguration].self, forKey: .testedConfigurations)
            knownIssues = try container.decodeIfPresent([KnownIssue].self, forKey: .knownIssues)
            workarounds = try container.decodeIfPresent([String].self, forKey: .workarounds)
        }
    }

    public struct TestedConfiguration: Decodable, Sendable, Equatable {
        public let macModel: String
        public let chip: String
        public let macOSVersion: String
        public let runtimeVersion: String
        public let testedOn: String
        public let testRecord: String

        private enum CodingKeys: String, CodingKey, CaseIterable {
            case macModel, chip, macOSVersion, runtimeVersion, testedOn, testRecord
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(strictlyKeyedBy: CodingKeys.self)
            macModel = try container.decode(String.self, forKey: .macModel)
            chip = try container.decode(String.self, forKey: .chip)
            macOSVersion = try container.decode(String.self, forKey: .macOSVersion)
            runtimeVersion = try container.decode(String.self, forKey: .runtimeVersion)
            testedOn = try container.decode(String.self, forKey: .testedOn)
            testRecord = try container.decode(String.self, forKey: .testRecord)
        }
    }

    public enum IssueSeverity: String, CaseIterable, Decodable, Sendable {
        case minor, major, blocker
    }

    public struct KnownIssue: Decodable, Sendable, Equatable {
        public let summary: String
        public let severity: IssueSeverity

        private enum CodingKeys: String, CodingKey, CaseIterable {
            case summary, severity
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(strictlyKeyedBy: CodingKeys.self)
            summary = try container.decode(String.self, forKey: .summary)
            severity = try container.decode(IssueSeverity.self, forKey: .severity)
        }
    }
}
