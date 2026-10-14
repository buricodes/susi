import CoreModels

public enum SteamError: UserFacingError, Equatable {
    case notSetUp
    case clientNotRunning
    case clientDidNotStart
    case requestRefused(exitCode: Int32)
    case gameDidNotStart(appID: Int)
    case processListUnavailable(exitCode: Int32)
    case cannotStop(errorNumber: Int32)

    public var category: FailureCategory {
        switch self {
        case .notSetUp, .clientNotRunning:
            .configurationError
        case .clientDidNotStart, .requestRefused, .gameDidNotStart, .processListUnavailable, .cannotStop:
            .unknown
        }
    }

    public var userMessage: String {
        switch self {
        case .notSetUp:
            "Steam is not set up yet."
        case .clientNotRunning:
            "Steam is not running."
        case .clientDidNotStart:
            "Steam could not be started, so the game was not started."
        case .requestRefused:
            "Steam did not accept the request to start the game."
        case .gameDidNotStart:
            "Steam did not start the game."
        case .processListUnavailable:
            "Susi could not check which programs are running."
        case .cannotStop:
            "The game could not be stopped."
        }
    }

    public var technicalDetail: String {
        switch self {
        case .notSetUp:
            "The steam library entry has no prefix"
        case .clientNotRunning:
            "No steam.exe process in the Steam prefix"
        case .clientDidNotStart:
            "The Steam client session ended before it was running"
        case .requestRefused(let exitCode):
            "A request to steam.exe exited with \(exitCode)"
        case .gameDidNotStart(let appID):
            "No process from app \(appID)'s folder within the start limit"
        case .processListUnavailable(let exitCode):
            "ps exited with \(exitCode)"
        case .cannotStop(let errorNumber):
            "kill failed with errno \(errorNumber)"
        }
    }

    public var suggestedActions: [SuggestedAction] {
        switch self {
        case .notSetUp:
            [SuggestedAction(title: "Choose Set Up Steam in the Library.")]
        case .gameDidNotStart:
            [
                SuggestedAction(
                    title: "Look in Steam's window for a message, such as an update to finish or terms to accept.")
            ]
        case .clientDidNotStart:
            [SuggestedAction(title: "Press Play on Steam and look at its status.")]
        default:
            []
        }
    }
}
