import Foundation

public struct FreezeWatchdog: Sendable {
    public enum Decision: Sendable, Equatable {
        case responsive
        case frozen
    }

    public static let checkInterval = Duration.seconds(5)
    public static let startupGrace = Duration.seconds(45)
    public static let window = Duration.seconds(60)
    public static let busyShare = 0.05

    private struct Sample: Sendable {
        let instant: ContinuousClock.Instant
        let processorSeconds: Double
    }

    private let startedAt: ContinuousClock.Instant
    private let grace: Duration
    private let span: Duration
    private var samples: [Sample] = []

    public init(
        startedAt: ContinuousClock.Instant, startupGrace: Duration = startupGrace, window: Duration = window
    ) {
        self.startedAt = startedAt
        grace = startupGrace
        span = window
    }

    public mutating func check(processorSeconds: Double, at now: ContinuousClock.Instant) -> Decision {
        if let last = samples.last, processorSeconds < last.processorSeconds {
            samples.removeAll()
        }
        samples.append(Sample(instant: now, processorSeconds: processorSeconds))
        while samples.count > 1, now - samples[1].instant >= span {
            samples.removeFirst()
        }
        guard now - startedAt >= grace, let first = samples.first, now - first.instant >= span
        else {
            return .responsive
        }
        let elapsed = (now - first.instant) / .seconds(1)
        return (processorSeconds - first.processorSeconds) / elapsed < Self.busyShare ? .frozen : .responsive
    }
}
