import LaunchKit
import Testing

@testable import LibraryFeature

struct StoreDownloadTests {
    private func followed(
        _ state: SteamDownload.State, done: Int64 = 310_000_000, of total: Int64 = 1_000_000_000,
        speed: Double = 0, isUpdate: Bool = false
    ) -> StoreDownload {
        StoreDownload(
            appID: 70,
            stage: .followed(
                SteamDownload(
                    appID: 70, state: state, isUpdate: isUpdate, downloadedBytes: done, totalBytes: total,
                    bytesPerSecond: speed)))
    }

    @Test func saysHowMuchIsDoneAndLeft() {
        let download = followed(.downloading, speed: 6_000_000)
        #expect(download.title.contains("31"))
        #expect(download.detail.contains("310 MB of 1 GB"))
        #expect(download.detail.hasSuffix("about 2 minutes left"))
    }

    @Test func countsLongDownloadsInHours() {
        let download = followed(.downloading, done: 0, of: 100_000_000_000, speed: 5_000_000)
        #expect(download.detail.hasSuffix("about 6 hours left"))
    }

    @Test func leavesOutTheTimeUntilTheSpeedIsKnown() {
        #expect(!followed(.downloading).detail.contains("left"))
    }

    @Test func neverClaimsADownloadIsCompleteWhileItRuns() {
        #expect(followed(.downloading, done: 1_000_000_000).percentage == 99.formatted(.percent))
        #expect(followed(.finishing, done: 1_000_000_000).percentage == 100.formatted(.percent))
    }

    @Test func showsNoBarBeforeThereIsProgress() {
        #expect(followed(.preparing).fraction == nil)
        #expect(StoreDownload(appID: 70, stage: .waitingForAnswer).fraction == nil)
        #expect(followed(.downloading, done: 0, of: 0).fraction == nil)
    }

    @Test func aStartedDownloadReplacesTheQuestion() {
        let started = SteamDownload(appID: 70, state: .preparing)
        let shown = StoreDownload.merged([started], asked: [70: .waitingForAnswer, 80: .openingSteam])
        #expect(shown.map(\.appID) == [70, 80])
        #expect(shown.first?.stage == .followed(started))
    }

    @Test func theRunningDownloadComesFirst() {
        let paused = SteamDownload(appID: 70, state: .paused)
        let running = SteamDownload(appID: 80, state: .downloading)
        #expect(StoreDownload.merged([paused, running], asked: [:]).map(\.appID) == [80, 70])
    }

    @Test func aPausedUpdateStaysOutOfTheWay() {
        let paused = SteamDownload(appID: 70, state: .paused, isUpdate: true)
        #expect(StoreDownload.merged([paused], asked: [:]).isEmpty)
    }

    @Test func aDownloadingGameLeavesReadyToInstall() {
        let games = [OwnedSteamGame(appID: 70, name: "One"), OwnedSteamGame(appID: 80, name: "Two")]
        let items = games.map(LibraryItem.notInstalled)
        let rows = DownloadingItem.all([followed(.downloading)], in: items)
        #expect(rows.map(\.item.name) == ["One"])
        let waiting = LibraryHighlights.readyToInstall(items, leavingOut: Set(rows.map(\.item.id)))
        #expect(waiting.map(\.name) == ["Two"])
    }
}
