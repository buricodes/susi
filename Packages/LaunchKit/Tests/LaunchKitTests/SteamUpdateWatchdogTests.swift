import Foundation
import LaunchKit
import Testing

struct SteamUpdateWatchdogTests {
    private let start = ContinuousClock.now

    private func log(_ kilobytes: Int...) -> String {
        (["[2026-10-14 20:00:59] Downloading update..."]
            + kilobytes.map { "[2026-10-14 20:01:02] Downloading update (\($0) of 336,229 KB)..." })
            .joined(separator: "\n")
    }

    @Test func waitsWhileTheDownloadMoves() {
        var watchdog = SteamUpdateWatchdog(startedAt: start)
        #expect(watchdog.check(log: log(100), at: start) == .keepWaiting)
        #expect(watchdog.check(log: log(100, 200), at: start + .seconds(200)) == .keepWaiting)
    }

    @Test func reportsAStalledDownload() {
        var watchdog = SteamUpdateWatchdog(startedAt: start)
        _ = watchdog.check(log: log(158), at: start)
        #expect(watchdog.check(log: log(158), at: start + .seconds(60)) == .keepWaiting)
        #expect(watchdog.check(log: log(158), at: start + .seconds(91)) == .stalled)
        #expect(watchdog.check(log: log(158), at: start + .seconds(120)) == .keepWaiting)
    }

    @Test func reportsEachFurtherStall() {
        var watchdog = SteamUpdateWatchdog(startedAt: start)
        _ = watchdog.check(log: log(158), at: start)
        let decisions = (1...3).map { watchdog.check(log: log(158), at: start + .seconds(91 * $0)) }
        #expect(decisions == [.stalled, .stalled, .stalled])
    }

    @Test func reportsAFinishedUpdate() {
        var watchdog = SteamUpdateWatchdog(startedAt: start)
        let finished = log(336_229) + "\n[2026-10-14 20:09:31] Verification complete"
        #expect(watchdog.check(log: finished, at: start) == .finished)
    }

    @Test func waitsWhenNoDownloadHasStarted() {
        var watchdog = SteamUpdateWatchdog(startedAt: start)
        #expect(watchdog.check(log: "", at: start + .seconds(600)) == .keepWaiting)
    }
}
