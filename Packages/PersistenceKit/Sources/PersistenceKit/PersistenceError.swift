import CoreModels

public enum PersistenceError: UserFacingError, Equatable {
    case unsafeName(String)
    case unreadable(path: String, reason: String)
    case corrupt(path: String, reason: String)
    case unsupportedVersion(found: Int, supported: Int)
    case unwritable(path: String, reason: String)
    case unencodable(name: String, reason: String)

    public var category: FailureCategory {
        switch self {
        case .unsafeName, .corrupt, .unsupportedVersion:
            .configurationError
        case .unreadable, .unwritable, .unencodable:
            .unknown
        }
    }

    public var userMessage: String {
        switch self {
        case .unsafeName:
            "This item's name cannot be used as a file name."
        case .unreadable, .corrupt:
            "Some saved settings could not be read and may be damaged."
        case .unsupportedVersion(let found, let supported) where found > supported:
            "These settings were saved by a newer version of the app. Update the app to use them."
        case .unsupportedVersion:
            "These settings were saved by an older version of the app and cannot be converted."
        case .unwritable, .unencodable:
            "Your settings could not be saved. Check that your disk has free space."
        }
    }

    public var technicalDetail: String {
        switch self {
        case .unsafeName(let name):
            "Unsafe document name: \(name)"
        case .unreadable(let path, let reason):
            "Cannot read \(path): \(reason)"
        case .corrupt(let path, let reason):
            "Cannot decode \(path): \(reason)"
        case .unsupportedVersion(let found, let supported):
            "Schema version \(found) found, version \(supported) supported"
        case .unwritable(let path, let reason):
            "Cannot write \(path): \(reason)"
        case .unencodable(let name, let reason):
            "Cannot encode \(name): \(reason)"
        }
    }
}
