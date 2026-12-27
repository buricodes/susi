import Foundation
import LaunchKit

public struct StoreDownload: Sendable, Equatable, Identifiable {
    public enum Stage: Sendable, Equatable {
        case openingSteam
        case waitingForAnswer
        case followed(SteamDownload)
    }

    public let appID: Int
    public let stage: Stage

    public var id: Int { appID }

    static func merged(_ followed: [SteamDownload], asked: [Int: Stage]) -> [StoreDownload] {
        let shown = followed.filter { !$0.isUpdate || $0.state != .paused }
        let known = Set(shown.map(\.appID))
        let isStopped = { (download: SteamDownload) in [.paused, .offline].contains(download.state) }
        let sorted = shown.filter { !isStopped($0) } + shown.filter(isStopped)
        let waiting = asked.filter { !known.contains($0.key) }.sorted { $0.key < $1.key }
        return sorted.map { StoreDownload(appID: $0.appID, stage: .followed($0)) }
            + waiting.map { StoreDownload(appID: $0.key, stage: $0.value) }
    }

    var needsAnswer: Bool {
        stage == .waitingForAnswer
    }

    var fraction: Double? {
        if case .followed(let download) = stage, download.state != .preparing { download.fraction } else { nil }
    }

    var percentage: String? {
        guard case .followed(let download) = stage, let fraction else {
            return nil
        }
        let highest = download.state == .finishing ? 100 : 99
        return min(Int(fraction * 100), highest).formatted(.percent)
    }

    var title: String {
        switch stage {
        case .openingSteam: "Opening Steam…"
        case .waitingForAnswer: "Waiting for you in Steam"
        case .followed(let download):
            [state(of: download), percentage].compactMap { $0 }.joined(separator: ", ")
        }
    }

    var detail: String {
        switch stage {
        case .openingSteam: "Opening Steam. This can take half a minute."
        case .waitingForAnswer: "Steam is asking where to put it. Press Install in the Steam window to start."
        case .followed(let download):
            switch download.state {
            case .preparing: "Steam is getting ready to download."
            case .finishing: "Downloaded. Steam is putting the files in place."
            case .downloading: [amount(of: download), timeLeft(of: download)].compactMap { $0 }.joined(separator: ", ")
            case .paused, .offline: [state(of: download), amount(of: download)].joined(separator: ", ")
            }
        }
    }

    private func state(of download: SteamDownload) -> String {
        switch download.state {
        case .preparing: "Getting ready…"
        case .downloading: download.isUpdate ? "Updating" : "Downloading"
        case .finishing: "Finishing…"
        case .paused: "Paused"
        case .offline: "No connection"
        }
    }

    private func amount(of download: SteamDownload) -> String {
        let style = ByteCountFormatStyle(style: .file)
        let amount = "\(download.downloadedBytes.formatted(style)) of \(download.totalBytes.formatted(style))"
        return [percentage, amount].compactMap { $0 }.joined(separator: ", ")
    }

    private func timeLeft(of download: SteamDownload) -> String? {
        guard let seconds = download.secondsLeft else {
            return nil
        }
        let minutes = Int((seconds / 60).rounded(.up))
        guard minutes >= 60 else {
            return minutes == 1 ? "about 1 minute left" : "about \(minutes) minutes left"
        }
        let hours = Int((seconds / 3600).rounded())
        return hours == 1 ? "about 1 hour left" : "about \(hours) hours left"
    }
}
