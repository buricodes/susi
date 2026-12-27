import Foundation
import Testing

@testable import LaunchKit

struct SteamContentLogTests {
    private static let started = [
        "[2026-10-18 20:52:11] AppID 1174180 state changed : Update Required,Update Queued,Update Running,",
        "[2026-10-18 20:52:20] AppID 1174180 App update changed : Running Update,Preallocating,",
        "[2026-10-18 20:52:20] AppID 1174180 update started : download 0/1000000000, store 0/0, stage 0/2000000000 ",
        "[2026-10-18 20:52:20] AppID 1174180 App update changed : Running Update,Downloading,Staging,",
        "[2026-10-18 20:52:30] Increasing target number of download connections to 9 (rate was 0.000, now 8.000)",
        "[2026-10-18 20:53:30] Current download rate: 16.000 Mbps",
    ]
    private static let paused = [
        "[2026-10-18 20:53:40] AppID 1174180 update canceled : Disabled (Suspended)",
        "[2026-10-18 20:53:40] AppID 1174180 App update changed : Running Update,Downloading,Staging,Stopping,",
        "[2026-10-18 20:53:40] AppID 1174180 App update changed : None",
        "[2026-10-18 20:53:40] AppID 1174180 state changed : Update Required,Update Queued,Update Started, (Suspended)",
    ]

    private func date(_ time: String) throws -> Date {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return try #require(formatter.date(from: "2026-10-18 \(time)"))
    }

    private func downloads(_ lines: [String], isSteamRunning: Bool = true, at time: String = "20:53:30") throws
        -> [SteamDownload]
    {
        SteamContentLog.downloads(
            from: lines.joined(separator: "\r\n"), isSteamRunning: isSteamRunning, at: try date(time))
    }

    @Test func addsUpTheSpeedsSteamWritesDown() throws {
        let download = try #require(try downloads(Self.started).first)
        #expect(download.appID == 1_174_180)
        #expect(download.state == .downloading)
        #expect(!download.isUpdate)
        #expect(download.downloadedBytes == 130_000_000)
        #expect(download.fraction == 0.13)
        #expect(download.secondsLeft == 435)
    }

    @Test func keepsCountingBetweenLinesButNotForever() throws {
        #expect(try downloads(Self.started, at: "20:53:40").first?.downloadedBytes == 150_000_000)
        #expect(try downloads(Self.started, at: "21:53:40").first?.downloadedBytes == 310_000_000)
    }

    @Test func showsAPausedDownloadWhereItStopped() throws {
        let download = try #require(try downloads(Self.started + Self.paused, at: "22:00:00").first)
        #expect(download.state == .paused)
        #expect(download.downloadedBytes == 150_000_000)
        #expect(download.secondsLeft == nil)
    }

    @Test func takesSteamsExactAmountWhenItResumes() throws {
        let resumed = [
            "[2026-10-18 21:17:22] AppID 1174180 update started : download 155000000/1000000000, store 0/0 ",
            "[2026-10-18 21:17:22] AppID 1174180 App update changed : Running Update,Downloading,Staging,",
        ]
        let download = try #require(try downloads(Self.started + Self.paused + resumed, at: "21:17:22").first)
        #expect(download.state == .downloading)
        #expect(download.downloadedBytes == 155_000_000)
    }

    @Test func forgetsAFinishedOrRemovedGame() throws {
        let ends = ["Fully Installed,", "Uninstalled,", "Fully Installed,App Running,"]
        for end in ends {
            let line = "[2026-10-18 21:00:00] AppID 1174180 state changed : \(end)"
            #expect(try downloads(Self.started + [line]).isEmpty)
        }
    }

    @Test func showsTheLastStepAsFinishing() throws {
        let line = "[2026-10-18 21:00:00] AppID 1174180 App update changed : Running Update,Committing,"
        let download = try #require(try downloads(Self.started + [line]).first)
        #expect(download.state == .finishing)
        #expect(download.fraction == 1)
    }

    @Test func treatsADownloadAsPausedWhenSteamIsClosedOrRestarted() throws {
        #expect(try downloads(Self.started, isSteamRunning: false, at: "22:00:00").first?.state == .paused)
        let restarted = Self.started + ["[2026-10-18 21:30:00] Client version: 1750000000"]
        let download = try #require(try downloads(restarted, at: "22:00:00").first)
        #expect(download.state == .paused)
        #expect(download.downloadedBytes == 130_000_000)
    }

    @Test func reportsALostConnection() throws {
        let lines = [
            "[2026-10-18 20:53:40] AppID 1174180 update canceled : No Details (No connection)",
            "[2026-10-18 20:53:40] AppID 1174180 state changed : Update Required,Update Started, (No connection)",
        ]
        #expect(try downloads(Self.started + lines).first?.state == .offline)
    }

    @Test func marksAnUpdateOfAnInstalledGame() throws {
        let line = "[2026-10-18 20:52:12] AppID 70 state changed : Update Required,Fully Installed,Update Running,"
        #expect(try downloads([line]).first?.isUpdate == true)
    }

    @Test func ignoresLinesItDoesNotUnderstand() throws {
        let lines = [
            "", "[", "[]", "]", "[2026-10-18 20:52:11]", "[nonsense] AppID 5 update started : download 5/1,",
            "[2026-10-18 20:52:11] AppID -5 update started : download 0/10,",
            "[2026-10-18 20:52:11] AppID 5 update started : download 99999999999999999999/1,",
            "[2026-10-18 20:52:11] Current download rate: nan Mbps",
            "[2026-10-18 20:52:11] Current download rate: 99999999999999 Mbps",
        ]
        #expect(try downloads(lines).isEmpty)
        #expect(try downloads(Self.started + lines).first?.downloadedBytes == 130_000_000)
    }

    @Test func leavesOutGamesWithoutAManifest() throws {
        let fixture = try SteamPrefixFixture()
        let logs = fixture.client.appending(path: "logs")
        try FileManager.default.createDirectory(at: logs, withIntermediateDirectories: true)
        try Data(Self.started.joined(separator: "\n").utf8).write(to: logs.appending(path: "content_log.txt"))
        let now = try date("20:53:30")
        #expect(SteamContentLog.downloads(in: fixture.wineprefix, isSteamRunning: true, at: now).isEmpty)
        try fixture.addGame(appID: "1174180", name: "Game", installdir: "Game", program: nil)
        #expect(SteamContentLog.downloads(in: fixture.wineprefix, isSteamRunning: true, at: now).count == 1)
    }

    @Test func readsOnlyTheEndOfALargeFile() throws {
        let fixture = try SteamPrefixFixture()
        let file = fixture.root.appending(path: "large.txt")
        try Data("startfinish".utf8).write(to: file)
        #expect(FileTail.text(of: file, maximumBytes: 6) == "finish")
        #expect(FileTail.text(of: file, maximumBytes: 100) == "startfinish")
        #expect(FileTail.text(of: fixture.root.appending(path: "missing.txt"), maximumBytes: 6) == nil)
    }
}
