import CoreModels
import Foundation
import ProfileKit

public enum LaunchOutcome: Sendable, Equatable, Codable {
    case exited(code: Int32)
    case crashed(signal: Int32)
    case stoppedByUser

    init(_ exit: ProcessExit, stoppedByUser: Bool) {
        switch (exit, stoppedByUser) {
        case (_, true):
            self = .stoppedByUser
        case (.exited(let code), false):
            self = .exited(code: code)
        case (.killed(let signal), false):
            self = .crashed(signal: signal)
        }
    }

    public var explanation: String? {
        switch self {
        case .exited(code: 3):
            "A part of the game or of Wine stopped itself on purpose (exit code 3). This often means the runtime "
                + "cannot provide something the game needs, such as its graphics."
        case .crashed(let signal):
            "The game crashed (signal \(signal))."
        default:
            nil
        }
    }

    public var failureCategory: FailureCategory? {
        switch self {
        case .exited(code: 0), .stoppedByUser:
            nil
        case .exited:
            .unknown
        case .crashed:
            .crash
        }
    }
}

public enum LaunchPhase: Sendable, Equatable {
    case creatingEnvironment
    case updatingEnvironment
    case startingGame
}

public enum LaunchStart: Sendable, Equatable {
    case running(logs: URL)
    case finished(LaunchOutcome, logs: URL)
}

public struct LaunchRequest: Sendable {
    public let gameID: GameID
    public let profile: ValidatedProfile
    public let gameFolder: URL

    public init(gameID: GameID, profile: ValidatedProfile, gameFolder: URL) {
        self.gameID = gameID
        self.profile = profile
        self.gameFolder = gameFolder
    }
}
