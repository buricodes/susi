import CoreModels

public enum ProfileValidationError: UserFacingError, Equatable {
    case tooLarge(bytes: Int)
    case notJSON(reason: String)
    case unsupportedSchemaVersion(Int)
    case unknownField(String)
    case missingField(String)
    case invalidValue(field: String, reason: String)
    case pathOutsideGameFolder(String)

    public var category: FailureCategory {
        .configurationError
    }

    public var userMessage: String {
        switch self {
        case .unsupportedSchemaVersion:
            "This game profile was made for a different version of the app and was not used."
        case .pathOutsideGameFolder:
            "This game profile points outside the game's folder, so it was not used."
        default:
            "This game profile is not valid, so it was not used."
        }
    }

    public var technicalDetail: String {
        switch self {
        case .tooLarge(let bytes):
            "Profile is \(bytes) bytes; the limit is \(ProfileRules.maximumFileBytes)"
        case .notJSON(let reason):
            "Profile is not a JSON object: \(reason)"
        case .unsupportedSchemaVersion(let version):
            "Schema version \(version); supported version is \(ProfileRules.supportedSchemaVersion)"
        case .unknownField(let field):
            "Unknown field \(field)"
        case .missingField(let field):
            "Missing required field \(field)"
        case .invalidValue(let field, let reason):
            "Field \(field) \(reason)"
        case .pathOutsideGameFolder(let path):
            "Path \(path) resolves outside the game folder"
        }
    }
}
