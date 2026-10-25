import CoreModels
import LaunchKit

public enum GameActivity: Sendable, Equatable {
    case idle
    case preparing
    case startingInSteam
    case settingUpEnvironment
    case updatingEnvironment
    case installingComponent(WindowsComponentID)
    case running
    case stopping
    case backingUp
    case restoring
    case finished(LaunchOutcome)
    case closed
    case failed(message: String, suggestions: [String])

    public var title: String {
        switch self {
        case .idle:
            "Ready"
        case .preparing:
            "Starting…"
        case .startingInSteam:
            "Starting in Steam…"
        case .settingUpEnvironment:
            "Setting up Windows environment…"
        case .updatingEnvironment:
            "Updating Windows environment…"
        case .installingComponent(let component):
            "Installing \(component.displayName)…"
        case .running:
            "Running"
        case .stopping:
            "Stopping…"
        case .backingUp:
            "Backing up Windows environment…"
        case .restoring:
            "Restoring Windows environment…"
        case .finished(.exited(code: 0)):
            "Closed"
        case .finished(.exited(let code)):
            "Closed with error code \(code)"
        case .finished(.crashed):
            "Crashed"
        case .finished(.programCrashed):
            "A program inside the game crashed"
        case .finished(.stoppedByUser):
            "Stopped"
        case .closed:
            "Not running"
        case .failed:
            "Could not start"
        }
    }

    public var symbolName: String {
        switch self {
        case .idle:
            "circle"
        case .preparing, .startingInSteam, .stopping:
            "hourglass"
        case .settingUpEnvironment, .updatingEnvironment, .installingComponent, .backingUp, .restoring:
            "gearshape.2"
        case .running:
            "play.circle.fill"
        case .finished(.exited(code: 0)), .finished(.stoppedByUser), .closed:
            "stop.circle"
        case .finished:
            "exclamationmark.triangle.fill"
        case .failed:
            "xmark.octagon.fill"
        }
    }

    public enum Kind: Int, Sendable, Comparable {
        case bad
        case busy
        case running
        case ended
        case ready

        public static func < (lhs: Kind, rhs: Kind) -> Bool {
            lhs.rawValue < rhs.rawValue
        }
    }

    public var kind: Kind {
        switch self {
        case .idle:
            .ready
        case .running:
            .running
        case .finished(.exited(code: 0)), .finished(.stoppedByUser), .closed:
            .ended
        case .finished, .failed:
            .bad
        default:
            .busy
        }
    }

    public var explanation: String? {
        if case .finished(let outcome) = self {
            return outcome.explanation
        }
        return nil
    }

    public var isActive: Bool {
        switch self {
        case .preparing, .startingInSteam, .settingUpEnvironment, .updatingEnvironment, .installingComponent, .running,
            .stopping, .backingUp, .restoring:
            true
        case .idle, .finished, .closed, .failed:
            false
        }
    }
}
