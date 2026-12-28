import CoreModels

public enum UpdateError: UserFacingError, Equatable {
    case checkFailed(reason: String)
    case untrusted(reason: String)
    case downloadFailed(reason: String)
    case cannotReplace(path: String)
    case installFailed(reason: String)

    public var category: FailureCategory {
        .unknown
    }

    public var userMessage: String {
        switch self {
        case .checkFailed:
            "Susi could not check for updates. Check your internet connection and try again."
        case .untrusted:
            "Susi did not install this update because it could not confirm that it is genuine."
        case .downloadFailed:
            "The update could not be downloaded. Your current version still works."
        case .cannotReplace:
            "Susi cannot update itself where it is now. Move Susi to the Applications folder and open it from there."
        case .installFailed:
            "The update could not be installed. Your current version still works."
        }
    }

    public var technicalDetail: String {
        switch self {
        case .checkFailed(let reason): "Update check failed: \(reason)"
        case .untrusted(let reason): "Update refused: \(reason)"
        case .downloadFailed(let reason): "Update download failed: \(reason)"
        case .cannotReplace(let path): "Cannot replace \(path)"
        case .installFailed(let reason): "Update install failed: \(reason)"
        }
    }
}
