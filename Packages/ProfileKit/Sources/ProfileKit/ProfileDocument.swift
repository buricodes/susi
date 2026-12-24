import CoreModels

public struct ProfileDocument: Decodable, Sendable, Equatable {
    public let schemaVersion: Int
    public let profileId: String
    public let profileVersion: Int
    public let displayName: String
    public let identifiers: Identifiers?
    public let installation: Installation
    public let runtime: Runtime
    public let graphics: Graphics
    public let dependencies: [String]?
    public let launch: Launch?
    public let compatibility: Compatibility

    private enum CodingKeys: String, CodingKey, CaseIterable {
        case schemaVersion, profileId, profileVersion, displayName, identifiers, installation, runtime, graphics
        case dependencies, launch, compatibility
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(strictlyKeyedBy: CodingKeys.self)
        schemaVersion = try container.decode(Int.self, forKey: .schemaVersion)
        profileId = try container.decode(String.self, forKey: .profileId)
        profileVersion = try container.decode(Int.self, forKey: .profileVersion)
        displayName = try container.decode(String.self, forKey: .displayName)
        identifiers = try container.decodeIfPresent(Identifiers.self, forKey: .identifiers)
        installation = try container.decode(Installation.self, forKey: .installation)
        runtime = try container.decode(Runtime.self, forKey: .runtime)
        graphics = try container.decode(Graphics.self, forKey: .graphics)
        dependencies = try container.decodeIfPresent([String].self, forKey: .dependencies)
        launch = try container.decodeIfPresent(Launch.self, forKey: .launch)
        compatibility = try container.decode(Compatibility.self, forKey: .compatibility)
    }
}

extension ProfileDocument {
    public struct Identifiers: Decodable, Sendable, Equatable {
        public let steamAppId: Int?
        public let executableSHA256: [String]?

        private enum CodingKeys: String, CodingKey, CaseIterable {
            case steamAppId, executableSHA256
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(strictlyKeyedBy: CodingKeys.self)
            steamAppId = try container.decodeIfPresent(Int.self, forKey: .steamAppId)
            executableSHA256 = try container.decodeIfPresent([String].self, forKey: .executableSHA256)
        }
    }

    public enum InstallationMethod: String, CaseIterable, Decodable, Sendable {
        case localInstaller, existingFolder, steam
    }

    public struct Installation: Decodable, Sendable, Equatable {
        public let method: InstallationMethod
        public let executableRelativePath: String
        public let workingDirectoryRelativePath: String?

        private enum CodingKeys: String, CodingKey, CaseIterable {
            case method, executableRelativePath, workingDirectoryRelativePath
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(strictlyKeyedBy: CodingKeys.self)
            method = try container.decode(InstallationMethod.self, forKey: .method)
            executableRelativePath = try container.decode(String.self, forKey: .executableRelativePath)
            workingDirectoryRelativePath = try container.decodeIfPresent(
                String.self, forKey: .workingDirectoryRelativePath)
        }
    }

    public struct Runtime: Decodable, Sendable, Equatable {
        public let runtimeId: String
        public let minimumVersion: String?
        public let testedVersions: [String]?

        private enum CodingKeys: String, CodingKey, CaseIterable {
            case runtimeId, minimumVersion, testedVersions
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(strictlyKeyedBy: CodingKeys.self)
            runtimeId = try container.decode(String.self, forKey: .runtimeId)
            minimumVersion = try container.decodeIfPresent(String.self, forKey: .minimumVersion)
            testedVersions = try container.decodeIfPresent([String].self, forKey: .testedVersions)
        }
    }

    public struct Graphics: Decodable, Sendable, Equatable {
        public let backend: GraphicsBackend
        public let programOverrides: [String: GraphicsBackend]?

        private enum CodingKeys: String, CodingKey, CaseIterable {
            case backend, programOverrides
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(strictlyKeyedBy: CodingKeys.self)
            backend = try container.decode(GraphicsBackend.self, forKey: .backend)
            programOverrides = try container.decodeIfPresent([String: GraphicsBackend].self, forKey: .programOverrides)
        }
    }

    public enum DLLOverride: String, CaseIterable, Decodable, Sendable {
        case native
        case builtin
        case nativeThenBuiltin = "native,builtin"
        case builtinThenNative = "builtin,native"
        case disabled
    }

    public struct Launch: Decodable, Sendable, Equatable {
        public let arguments: [String]?
        public let environment: [String: String]?
        public let dllOverrides: [String: DLLOverride]?
        public let programArguments: [String: [String]]?

        private enum CodingKeys: String, CodingKey, CaseIterable {
            case arguments, environment, dllOverrides, programArguments
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(strictlyKeyedBy: CodingKeys.self)
            arguments = try container.decodeIfPresent([String].self, forKey: .arguments)
            environment = try container.decodeIfPresent([String: String].self, forKey: .environment)
            dllOverrides = try container.decodeIfPresent([String: DLLOverride].self, forKey: .dllOverrides)
            programArguments = try container.decodeIfPresent([String: [String]].self, forKey: .programArguments)
        }
    }
}
