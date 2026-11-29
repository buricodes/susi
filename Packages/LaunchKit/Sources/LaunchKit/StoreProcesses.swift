import Foundation

public struct StoreProcesses: Sendable, Equatable {
    public let isLauncherRunning: Bool
    public let gameSeconds: [String: Double]
    public let backgroundSeconds: Double

    public static func sort(
        _ programs: [RunningProgram], launcher: [String], background: [String], games: [String: [String]]
    ) -> StoreProcesses {
        var gameSeconds: [String: Double] = [:]
        var backgroundSeconds = 0.0
        for program in programs {
            if let game = games.first(where: { WindowsProcessList.isRunning(program, from: $0.value) })?.key {
                gameSeconds[game, default: 0] += program.processorSeconds
            } else if WindowsProcessList.isRunning(program, from: background) {
                backgroundSeconds += program.processorSeconds
            }
        }
        return StoreProcesses(
            isLauncherRunning: programs.contains { WindowsProcessList.isRunning($0, from: launcher) },
            gameSeconds: gameSeconds, backgroundSeconds: backgroundSeconds)
    }
}

public struct BackgroundLoad: Sendable {
    public static let window = Duration.seconds(60)
    public static let busyShare = 0.5

    private struct Sample: Sendable {
        let instant: ContinuousClock.Instant
        let processorSeconds: Double
    }

    private let span: Duration
    private var samples: [Sample] = []

    public init(window: Duration = window) {
        span = window
    }

    public mutating func isBusy(processorSeconds: Double, at now: ContinuousClock.Instant) -> Bool {
        if let last = samples.last, processorSeconds < last.processorSeconds {
            samples.removeAll()
        }
        samples.append(Sample(instant: now, processorSeconds: processorSeconds))
        while samples.count > 1, now - samples[1].instant >= span {
            samples.removeFirst()
        }
        guard let first = samples.first, now - first.instant >= span else {
            return false
        }
        let elapsed = (now - first.instant) / .seconds(1)
        return (processorSeconds - first.processorSeconds) / elapsed >= Self.busyShare
    }
}
