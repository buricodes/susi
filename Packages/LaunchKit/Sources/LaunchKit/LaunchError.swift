import CoreModels
import RuntimeKit

public enum LaunchError: UserFacingError, Equatable {
    case alreadyRunning(GameID)
    case notRunning(GameID)
    case runtimeUnavailable(RuntimeError)
    case executableMissing(path: String)
    case cannotStart(path: String, reason: String)

    public var category: FailureCategory {
        switch self {
        case .alreadyRunning, .notRunning:
            .configurationError
        case .runtimeUnavailable(let error):
            error.category
        case .executableMissing:
            .configurationError
        case .cannotStart:
            .runtimeMissing
        }
    }

    public var userMessage: String {
        switch self {
        case .alreadyRunning:
            "This game is already running."
        case .notRunning:
            "This game is not running."
        case .runtimeUnavailable(let error):
            error.userMessage
        case .executableMissing:
            "The game's program file could not be found. Check that the game is installed."
        case .cannotStart:
            "The game could not be started."
        }
    }

    public var technicalDetail: String {
        switch self {
        case .alreadyRunning(let game):
            "Game \(game) already has a launch session"
        case .notRunning(let game):
            "Game \(game) has no launch session"
        case .runtimeUnavailable(let error):
            error.technicalDetail
        case .executableMissing(let path):
            "Executable not found: \(path)"
        case .cannotStart(let path, let reason):
            "Cannot start \(path): \(reason)"
        }
    }

    public var suggestedActions: [SuggestedAction] {
        if case .runtimeUnavailable(let error) = self {
            return error.suggestedActions
        }
        return []
    }
}
