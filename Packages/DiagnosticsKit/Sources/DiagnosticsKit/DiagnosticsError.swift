import CoreModels

public enum DiagnosticsError: UserFacingError, Equatable {
    case unsafeDirectoryName(String)
    case logDirectoryUnavailable(path: String, reason: String)
    case logFileUnavailable(path: String, reason: String)
    case exportFailed(path: String, reason: String)

    public var category: FailureCategory {
        switch self {
        case .unsafeDirectoryName:
            .configurationError
        case .logDirectoryUnavailable, .logFileUnavailable, .exportFailed:
            .unknown
        }
    }

    public var userMessage: String {
        switch self {
        case .unsafeDirectoryName:
            "This game's identifier cannot be used as a folder name for its logs."
        case .logDirectoryUnavailable, .logFileUnavailable:
            "The launch logs could not be saved. Check that your disk has free space."
        case .exportFailed:
            "The diagnostics file could not be saved. Check that your disk has free space."
        }
    }

    public var technicalDetail: String {
        switch self {
        case .unsafeDirectoryName(let name):
            "Unsafe log directory name: \(name)"
        case .logDirectoryUnavailable(let path, let reason):
            "Cannot create log directory \(path): \(reason)"
        case .logFileUnavailable(let path, let reason):
            "Cannot write log file \(path): \(reason)"
        case .exportFailed(let path, let reason):
            "Cannot export diagnostics to \(path): \(reason)"
        }
    }
}
