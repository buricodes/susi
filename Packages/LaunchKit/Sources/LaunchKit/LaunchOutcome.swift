import CoreModels
import Foundation
import ProfileKit

public enum LaunchOutcome: Sendable, Equatable, Codable {
    case exited(code: Int32)
    case crashed(signal: Int32)
    case programCrashed
    case stoppedByUser

    init(_ exit: ProcessExit, stoppedByUser: Bool, crashReported: Bool = false) {
        switch (exit, stoppedByUser) {
        case (_, true):
            self = .stoppedByUser
        case (_, false) where crashReported:
            self = .programCrashed
        case (.exited(let code), false):
            self = .exited(code: code)
        case (.killed(let signal), false):
            self = .crashed(signal: signal)
        }
    }

    public var explanation: String? {
        switch self {
        case .exited(code: 3):
            "A part of the program or of Wine stopped itself on purpose (exit code 3). This often means the runtime "
                + "cannot provide something the program needs, such as its graphics."
        case .crashed(let signal):
            "The program crashed (signal \(signal))."
        case .programCrashed:
            "A Windows program crashed. Wine wrote the details to the error log."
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
        case .crashed, .programCrashed:
            .crash
        }
    }
}

public enum LaunchPhase: Sendable, Equatable {
    case creatingEnvironment
    case updatingEnvironment
    case installingComponent(WindowsComponentID)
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
    public let showsPerformanceOverlay: Bool
    public let dlssPrograms: Set<String>
    public let opensFromDesktop: Bool

    public init(
        gameID: GameID, profile: ValidatedProfile, gameFolder: URL, showsPerformanceOverlay: Bool = false,
        dlssPrograms: Set<String> = [], opensFromDesktop: Bool = false
    ) {
        self.gameID = gameID
        self.profile = profile
        self.gameFolder = gameFolder
        self.showsPerformanceOverlay = showsPerformanceOverlay
        self.dlssPrograms = dlssPrograms
        self.opensFromDesktop = opensFromDesktop
    }
}
