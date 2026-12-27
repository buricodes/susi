import Foundation

public struct SteamUpdateWatchdog: Sendable {
    public enum Decision: Sendable, Equatable {
        case keepWaiting
        case finished
        case stalled
    }

    public static let logRelativePath = "logs/bootstrap_log.txt"
    public static let checkInterval = Duration.seconds(15)
    public static let stallLimit = Duration.seconds(90)
    public static let restartLimit = 3
    static let downloadingMarker = "Downloading update ("
    static let finishedMarker = "Verification complete"

    private var lastProgress: String?
    private var lastChange: ContinuousClock.Instant

    public init(startedAt: ContinuousClock.Instant) {
        lastChange = startedAt
    }

    public mutating func check(log: String, at now: ContinuousClock.Instant) -> Decision {
        let lines = log.split(separator: "\n")
        guard
            let lastDownload = lines.lastIndex(where: { $0.contains(Self.downloadingMarker) })
        else {
            return .keepWaiting
        }
        if lines[lastDownload...].contains(where: { $0.contains(Self.finishedMarker) }) {
            return .finished
        }
        let progress = String(lines[lastDownload])
        if progress != lastProgress {
            lastProgress = progress
            lastChange = now
            return .keepWaiting
        }
        guard now - lastChange >= Self.stallLimit else {
            return .keepWaiting
        }
        lastChange = now
        return .stalled
    }
}
