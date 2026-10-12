import CoreModels

public enum InstallError: UserFacingError, Equatable {
    case installerMissing(path: String)
    case alreadyInstalling(GameID)
    case notInstalling(GameID)
    case cancelled
    case installerFailed(LaunchOutcome)

    public var category: FailureCategory {
        switch self {
        case .installerMissing, .alreadyInstalling, .notInstalling:
            .configurationError
        case .cancelled:
            .unknown
        case .installerFailed(let outcome):
            outcome.failureCategory ?? .unknown
        }
    }

    public var userMessage: String {
        switch self {
        case .installerMissing:
            "The installer file could not be found."
        case .alreadyInstalling:
            "This game is already being installed."
        case .notInstalling:
            "This game is not being installed."
        case .cancelled:
            "The installation was cancelled and everything it created was removed."
        case .installerFailed:
            "The installer did not finish successfully, so everything it created was removed."
        }
    }

    public var technicalDetail: String {
        switch self {
        case .installerMissing(let path):
            "Installer not found: \(path)"
        case .alreadyInstalling(let game):
            "Game \(game) already has an installation running"
        case .notInstalling(let game):
            "Game \(game) has no installation running"
        case .cancelled:
            "Installation cancelled by the user"
        case .installerFailed(let outcome):
            "Installer ended with \(outcome)"
        }
    }
}
