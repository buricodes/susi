import CoreModels

public enum EpicError: UserFacingError, Equatable {
    case notSetUp
    case requestRefused(exitCode: Int32)
    case cannotStop(errorNumber: Int32)

    public var category: FailureCategory {
        switch self {
        case .notSetUp: .configurationError
        case .requestRefused, .cannotStop: .unknown
        }
    }

    public var userMessage: String {
        switch self {
        case .notSetUp: "The Epic Games Launcher is not set up yet."
        case .requestRefused: "The Epic Games Launcher did not accept the request."
        case .cannotStop: "Susi could not close the game."
        }
    }

    public var technicalDetail: String {
        switch self {
        case .notSetUp: "The epic-games-launcher library entry has no prefix"
        case .requestRefused(let exitCode): "A request to EpicGamesLauncher.exe exited with \(exitCode)"
        case .cannotStop(let errorNumber): "Signalling a game process failed with errno \(errorNumber)"
        }
    }

    public var suggestedActions: [SuggestedAction] {
        switch self {
        case .notSetUp: [SuggestedAction(title: "Set up Epic Games under Stores in the sidebar.")]
        case .requestRefused: [SuggestedAction(title: "Open the Epic Games Launcher and look for a message.")]
        case .cannotStop: [SuggestedAction(title: "Close Epic Games from the Stores section in the sidebar.")]
        }
    }
}
