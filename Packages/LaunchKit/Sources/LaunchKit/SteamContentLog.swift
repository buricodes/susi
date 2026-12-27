import Foundation

public struct SteamContentLog {
    static let relativePath = "logs/content_log.txt"
    static let maximumBytes = 2 * 1_048_576
    static let longestRateGap: TimeInterval = 90
    static let bytesPerMegabit = 125_000.0
    static let sessionStart = "Client version: "
    static let appMarker = "AppID "
    static let rateMarkers = ["Current download rate: ", ", now "]

    private var downloads: [Int: SteamDownload] = [:]
    private var order: [Int] = []
    private var current: Int?
    private var lastRateAt: Date?
    private let timestamps: DateFormatter

    private init() {
        timestamps = DateFormatter()
        timestamps.locale = Locale(identifier: "en_US_POSIX")
        timestamps.dateFormat = "yyyy-MM-dd HH:mm:ss"
    }

    public static func downloads(in wineprefix: URL, isSteamRunning: Bool, at now: Date = .now) -> [SteamDownload] {
        let client = wineprefix.appending(path: SteamClient.clientFolderRelativePath, directoryHint: .isDirectory)
        guard let text = FileTail.text(of: client.appending(path: relativePath), maximumBytes: maximumBytes) else {
            return []
        }
        let found = downloads(from: text, isSteamRunning: isSteamRunning, at: now)
        guard !found.isEmpty else {
            return []
        }
        let known = SteamLibrary.manifestAppIDs(in: wineprefix)
        return found.filter { known.contains($0.appID) }
    }

    static func downloads(from text: String, isSteamRunning: Bool, at now: Date) -> [SteamDownload] {
        var log = SteamContentLog()
        for line in text.split(whereSeparator: \.isNewline) {
            log.read(line)
        }
        if isSteamRunning {
            log.advance(to: now)
        } else {
            log.endSession()
        }
        return log.order.compactMap { log.downloads[$0] }
    }

    private mutating func read(_ line: Substring) {
        guard line.first == "[", let end = line.firstIndex(of: "]") else {
            return
        }
        let time = line[..<end].dropFirst()
        let message = line[end...].dropFirst(2)
        if message.hasPrefix(Self.sessionStart) {
            endSession()
        } else if message.hasPrefix(Self.appMarker) {
            let words = message.dropFirst(Self.appMarker.count).split(separator: " ", maxSplits: 1)
            guard words.count == 2, let appID = Int(words[0]), appID > 0 else {
                return
            }
            read(words[1], about: appID, at: time)
        } else if let rate = rate(in: message), let date = date(time) {
            advance(to: date, megabitsPerSecond: rate)
        }
    }

    private mutating func read(_ event: Substring, about appID: Int, at time: Substring) {
        if let amounts = text(after: "update started : download ", in: event) {
            start(appID, amounts: amounts, at: date(time))
        } else if event.hasPrefix("update canceled") {
            if current == appID, let date = date(time) {
                advance(to: date)
            }
            stop(appID, as: .paused)
        } else if let step = text(after: "App update changed : ", in: event) {
            change(appID, step: step)
        } else if let flags = text(after: "state changed : ", in: event) {
            change(appID, flags: flags)
        }
    }

    private mutating func start(_ appID: Int, amounts: Substring, at date: Date?) {
        let numbers = amounts.prefix { $0 != "," }.split(separator: "/").compactMap { Int64($0) }
        guard numbers.count == 2, numbers[0] >= 0, numbers[1] >= numbers[0] else {
            return
        }
        update(appID) {
            $0.downloadedBytes = numbers[0]
            $0.totalBytes = numbers[1]
            $0.bytesPerSecond = 0
        }
        current = appID
        lastRateAt = date
    }

    private mutating func change(_ appID: Int, step: Substring) {
        guard !step.contains("Stopping") else {
            return
        }
        if step.contains("Downloading") {
            update(appID) { $0.state = .downloading }
        } else if step.contains("Committing") || step.contains("Verifying Staged") {
            update(appID) {
                $0.state = .finishing
                $0.downloadedBytes = $0.totalBytes
            }
            lastRateAt = nil
        } else if step.contains("Reconfiguring") || step.contains("Preallocating") {
            update(appID) { $0.state = .preparing }
        }
    }

    private mutating func change(_ appID: Int, flags: Substring) {
        let isInstalled = flags.contains("Fully Installed")
        if flags.contains("Uninstalled") || (isInstalled && !flags.contains("Update Running")) {
            forget(appID)
            return
        }
        guard flags.contains("Update") else {
            return
        }
        update(appID) { $0.isUpdate = isInstalled }
        if flags.contains("(Suspended)") || flags.contains("(Update delayed") {
            stop(appID, as: .paused)
        } else if flags.contains("(No connection)") {
            stop(appID, as: .offline)
        }
    }

    private mutating func update(_ appID: Int, _ change: (inout SteamDownload) -> Void) {
        if downloads[appID] == nil {
            order.append(appID)
        }
        change(&downloads[appID, default: SteamDownload(appID: appID, state: .preparing)])
    }

    private mutating func stop(_ appID: Int, as state: SteamDownload.State) {
        guard downloads[appID] != nil else {
            return
        }
        update(appID) {
            $0.state = state
            $0.bytesPerSecond = 0
        }
        if current == appID {
            current = nil
            lastRateAt = nil
        }
    }

    private mutating func forget(_ appID: Int) {
        downloads[appID] = nil
        order.removeAll { $0 == appID }
        if current == appID {
            current = nil
            lastRateAt = nil
        }
    }

    private mutating func endSession() {
        for appID in order {
            stop(appID, as: .paused)
        }
    }

    private mutating func advance(to date: Date, megabitsPerSecond rate: Double? = nil) {
        guard let current, var download = downloads[current], let lastRateAt else {
            return
        }
        let bytesPerSecond = rate.map { $0 * Self.bytesPerMegabit } ?? download.bytesPerSecond
        let seconds = min(max(date.timeIntervalSince(lastRateAt), 0), Self.longestRateGap)
        let remaining = Double(download.totalBytes - download.downloadedBytes)
        download.downloadedBytes += Int64(min(bytesPerSecond * seconds, remaining))
        download.bytesPerSecond = bytesPerSecond
        downloads[current] = download
        self.lastRateAt = date
    }

    private func date(_ time: Substring) -> Date? {
        timestamps.date(from: String(time))
    }

    private func rate(in message: Substring) -> Double? {
        Self.rateMarkers.lazy.compactMap { marker in
            text(after: marker, in: message).flatMap { Double($0.prefix { $0.isNumber || $0 == "." }) }
        }
        .first { $0.isFinite && $0 >= 0 && $0 < 1_000_000 }
    }

    private func text(after marker: String, in line: Substring) -> Substring? {
        line.range(of: marker).map { line[$0.upperBound...] }
    }
}
