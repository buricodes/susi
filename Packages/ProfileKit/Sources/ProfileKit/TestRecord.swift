import CoreModels

public struct TestRecord: Decodable, Sendable, Equatable {
    public enum Step: String, CaseIterable, Decodable, Sendable {
        case configuration, freshPrefix, install, launch, play, relaunch, inputAudioDisplay, performance, diagnostics
    }

    public enum StepResult: String, CaseIterable, Decodable, Sendable {
        case pass, fail, notRun
    }

    public struct StepOutcome: Decodable, Sendable, Equatable {
        public let step: Step
        public let result: StepResult
        public let notes: String

        private enum CodingKeys: String, CodingKey, CaseIterable {
            case step, result, notes
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(strictlyKeyedBy: CodingKeys.self)
            step = try container.decode(Step.self, forKey: .step)
            result = try container.decode(StepResult.self, forKey: .result)
            notes = try container.decode(String.self, forKey: .notes)
        }
    }

    public struct Configuration: Decodable, Sendable, Equatable {
        public let macModel: String
        public let chip: String
        public let macOSVersion: String
        public let runtimeId: String
        public let runtimeVersion: String
        public let runtimeBuild: String
        public let graphicsBackend: GraphicsBackend
        public let programOverrides: [String: GraphicsBackend]?
        public let titleVersion: String
        public let source: String
        public let executableSHA256: String

        private enum CodingKeys: String, CodingKey, CaseIterable {
            case macModel, chip, macOSVersion, runtimeId, runtimeVersion, runtimeBuild, graphicsBackend
            case programOverrides, titleVersion, source, executableSHA256
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(strictlyKeyedBy: CodingKeys.self)
            macModel = try container.decode(String.self, forKey: .macModel)
            chip = try container.decode(String.self, forKey: .chip)
            macOSVersion = try container.decode(String.self, forKey: .macOSVersion)
            runtimeId = try container.decode(String.self, forKey: .runtimeId)
            runtimeVersion = try container.decode(String.self, forKey: .runtimeVersion)
            runtimeBuild = try container.decode(String.self, forKey: .runtimeBuild)
            graphicsBackend = try container.decode(GraphicsBackend.self, forKey: .graphicsBackend)
            programOverrides = try container.decodeIfPresent([String: GraphicsBackend].self, forKey: .programOverrides)
            titleVersion = try container.decode(String.self, forKey: .titleVersion)
            source = try container.decode(String.self, forKey: .source)
            executableSHA256 = try container.decode(String.self, forKey: .executableSHA256)
        }
    }

    public let schemaVersion: Int
    public let profileId: String
    public let profileVersion: Int
    public let testedOn: String
    public let tester: String
    public let configuration: Configuration
    public let steps: [StepOutcome]
    public let performance: String

    private enum CodingKeys: String, CodingKey, CaseIterable {
        case schemaVersion, profileId, profileVersion, testedOn, tester, configuration, steps, performance
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(strictlyKeyedBy: CodingKeys.self)
        schemaVersion = try container.decode(Int.self, forKey: .schemaVersion)
        profileId = try container.decode(String.self, forKey: .profileId)
        profileVersion = try container.decode(Int.self, forKey: .profileVersion)
        testedOn = try container.decode(String.self, forKey: .testedOn)
        tester = try container.decode(String.self, forKey: .tester)
        configuration = try container.decode(Configuration.self, forKey: .configuration)
        steps = try container.decode([StepOutcome].self, forKey: .steps)
        performance = try container.decode(String.self, forKey: .performance)
    }

    public var allStepsPassed: Bool {
        steps.allSatisfy { $0.result == .pass }
    }

    public func supports(_ status: CompatibilityStatus) -> Bool {
        switch status {
        case .verified: allStepsPassed
        case .partiallyWorking: passed(.launch) && passed(.play)
        case .knownIssues: steps.contains { $0.result == .fail }
        case .incompatible: !passed(.play)
        case .untested: true
        }
    }

    private func passed(_ step: Step) -> Bool {
        steps.contains { $0.step == step && $0.result == .pass }
    }
}
