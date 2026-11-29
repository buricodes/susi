import CoreModels

public enum EpicError: UserFacingError, Equatable {
    case notSetUp
    case requestRefused(exitCode: Int32)

    public var category: FailureCategory {
        switch self {
        case .notSetUp: .configurationError
        case .requestRefused: .unknown
        }
    }

    public var userMessage: String {
        switch self {
        case .notSetUp: "The Epic Games Launcher is not set up yet."
        case .requestRefused: "The Epic Games Launcher did not accept the request."
        }
    }

    public var technicalDetail: String {
        switch self {
        case .notSetUp: "The epic-games-launcher library entry has no prefix"
        case .requestRefused(let exitCode): "A request to EpicGamesLauncher.exe exited with \(exitCode)"
        }
    }

    public var suggestedActions: [SuggestedAction] {
        switch self {
        case .notSetUp: [SuggestedAction(title: "Set up Epic Games under Stores in the sidebar.")]
        case .requestRefused: [SuggestedAction(title: "Open the Epic Games Launcher and look for a message.")]
        }
    }
}
