import Foundation

public struct SteamDownload: Sendable, Equatable, Identifiable {
    public enum State: Sendable, Equatable {
        case preparing
        case downloading
        case finishing
        case paused
        case offline
    }

    public let appID: Int
    public var state: State
    public var isUpdate: Bool
    public var downloadedBytes: Int64
    public var totalBytes: Int64
    public var bytesPerSecond: Double

    public var id: Int { appID }

    public init(
        appID: Int, state: State, isUpdate: Bool = false, downloadedBytes: Int64 = 0, totalBytes: Int64 = 0,
        bytesPerSecond: Double = 0
    ) {
        self.appID = appID
        self.state = state
        self.isUpdate = isUpdate
        self.downloadedBytes = downloadedBytes
        self.totalBytes = totalBytes
        self.bytesPerSecond = bytesPerSecond
    }

    public var fraction: Double? {
        totalBytes > 0 ? min(Double(downloadedBytes) / Double(totalBytes), 1) : nil
    }

    public var secondsLeft: Double? {
        guard state == .downloading, bytesPerSecond > 0, totalBytes > downloadedBytes else {
            return nil
        }
        return Double(totalBytes - downloadedBytes) / bytesPerSecond
    }
}
