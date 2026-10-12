import CoreModels
import LaunchKit

public enum GameActivity: Sendable, Equatable {
    case idle
    case preparing
    case running
    case stopping
    case finished(LaunchOutcome)
    case failed(message: String, suggestions: [String])

    public var title: String {
        switch self {
        case .idle:
            "Ready"
        case .preparing:
            "Starting…"
        case .running:
            "Running"
        case .stopping:
            "Stopping…"
        case .finished(.exited(code: 0)):
            "Closed"
        case .finished(.exited(let code)):
            "Closed with error code \(code)"
        case .finished(.crashed):
            "Crashed"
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

    public var isActive: Bool {
        switch self {
        case .preparing, .running, .stopping:
            true
        case .idle, .finished, .failed:
            false
        }
    }
}
