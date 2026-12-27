public enum ProgramKind: String, Codable, Sendable {
    case game
    case app

    var noun: String {
        switch self {
        case .game: "game"
        case .app: "app"
        }
    }

    var addTitle: String {
        switch self {
        case .game: "Add Game"
        case .app: "Add App"
        }
    }

    var startTitle: String {
        switch self {
        case .game: "Play"
        case .app: "Open"
        }
    }

    var startSymbol: String {
        switch self {
        case .game: "play.fill"
        case .app: "arrow.up.right"
        }
    }

    var stopTitle: String {
        switch self {
        case .game: "Stop"
        case .app: "Force Quit"
        }
    }

    var stopHelp: String? {
        switch self {
        case .game: nil
        case .app: "Closes the app without saving. To save first, close the app’s own window."
        }
    }
}
