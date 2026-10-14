import CoreModels
import LaunchKit

public enum GameActivity: Sendable, Equatable {
    case idle
    case preparing
    case settingUpEnvironment
    case updatingEnvironment
    case installingComponent(WindowsComponentID)
    case running
    case stopping
    case backingUp
    case restoring
    case finished(LaunchOutcome)
    case failed(message: String, suggestions: [String])

    public var title: String {
        switch self {
        case .idle:
            "Ready"
        case .preparing:
            "Starting…"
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
        case .failed:
            "Could not start"
        }
    }

    public var symbolName: String {
        switch self {
        case .idle:
            "circle"
        case .preparing, .stopping:
            "hourglass"
        case .settingUpEnvironment, .updatingEnvironment, .installingComponent, .backingUp, .restoring:
            "gearshape.2"
        case .running:
            "play.circle.fill"
        case .finished(.exited(code: 0)), .finished(.stoppedByUser):
            "stop.circle"
        case .finished:
            "exclamationmark.triangle.fill"
        case .failed:
            "xmark.octagon.fill"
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
        case .preparing, .settingUpEnvironment, .updatingEnvironment, .installingComponent, .running, .stopping,
            .backingUp, .restoring:
            true
        case .idle, .finished, .failed:
            false
        }
    }
}
