import Foundation

public struct SteamAchievement: Sendable, Equatable, Identifiable {
    public let id: String
    public let name: String
    public let detail: String
    public let image: URL?
    public let unlocked: Date?
    public let percentOfPlayers: Double?
}

public struct SteamGameDetails: Sendable, Equatable {
    public var achieved = 0
    public var achievementCount = 0
    public var recentAchievements: [SteamAchievement] = []
    public var nextAchievements: [SteamAchievement] = []
    public var developers: [String] = []
    public var publishers: [String] = []
    public var summary: String?
    public var playtimeMinutes: Int?
    public var lastPlayed: Date?

    public static let imageHosts: Set = [
        "shared.steamstatic.com", "shared.fastly.steamstatic.com", "shared.akamai.steamstatic.com",
        "shared.cloudflare.steamstatic.com",
    ]
    static let maximumFileBytes = 8 * 1_048_576
    static let summaryLength = 320
    static let listLimit = 6

    public static func read(appID: Int, in wineprefix: URL) -> SteamGameDetails? {
        guard appID > 0, let user = latestUser(in: wineprefix) else {
            return nil
        }
        var details = SteamGameDetails()
        details.readPlaytime(appID: appID, from: user.appending(path: "config/localconfig.vdf"))
        details.readLibraryCache(from: user.appending(path: "config/librarycache/\(appID).json"))
        return details == SteamGameDetails() ? nil : details
    }

    static func latestUser(in wineprefix: URL) -> URL? {
        let users = wineprefix.appending(path: SteamClient.clientFolderRelativePath, directoryHint: .isDirectory)
            .appending(path: "userdata", directoryHint: .isDirectory)
        let folders = (try? FileManager.default.contentsOfDirectory(at: users, includingPropertiesForKeys: nil)) ?? []
        return folders.filter { Int($0.lastPathComponent).map { $0 > 0 } ?? false }
            .compactMap { folder -> (URL, Date)? in
                let config = folder.appending(path: "config/localconfig.vdf")
                return (try? config.resourceValues(forKeys: [.contentModificationDateKey]))?
                    .contentModificationDate.map { (folder, $0) }
            }
            .max { $0.1 < $1.1 }?.0
    }

    private mutating func readPlaytime(appID: Int, from file: URL) {
        guard let text = Self.contents(of: file).flatMap({ String(bytes: $0, encoding: .utf8) }),
            let app = SteamKeyValues.parse(text)?.section("UserLocalConfigStore")?.section("Software")?
                .section("Valve")?.section("Steam")?.section("Apps")?.section(String(appID))
        else {
            return
        }
        playtimeMinutes = app.text("Playtime").flatMap(Int.init).flatMap { $0 > 0 ? $0 : nil }
        lastPlayed = app.text("LastPlayed").flatMap(TimeInterval.init).flatMap {
            $0 > 0 ? Date(timeIntervalSince1970: $0) : nil
        }
    }

    private mutating func readLibraryCache(from file: URL) {
        guard let data = Self.contents(of: file),
            let pairs = try? JSONSerialization.jsonObject(with: data) as? [[Any]]
        else {
            return
        }
        let sections = Dictionary(
            pairs.compactMap { pair -> (String, Any)? in
                guard pair.count == 2, let key = pair[0] as? String, let value = pair[1] as? [String: Any] else {
                    return nil
                }
                return (key, value["data"] as Any)
            }, uniquingKeysWith: { first, _ in first })
        if let achievements = sections["achievements"] as? [String: Any] {
            achieved = max(0, achievements["nAchieved"] as? Int ?? 0)
            achievementCount = max(achieved, achievements["nTotal"] as? Int ?? 0)
            recentAchievements = Self.achievements(achievements["vecHighlight"])
            nextAchievements = Self.achievements(achievements["vecUnachieved"])
        }
        if let associations = sections["associations"] as? [String: Any] {
            developers = Self.names(associations["rgDevelopers"])
            publishers = Self.names(associations["rgPublishers"])
        }
        if let descriptions = sections["descriptions"] as? [String: Any] {
            summary = (descriptions["strSnippet"] as? String ?? descriptions["strFullDescription"] as? String)
                .flatMap(Self.plainText)
        }
    }

    private static func achievements(_ value: Any?) -> [SteamAchievement] {
        guard let list = value as? [[String: Any]] else {
            return []
        }
        return list.prefix(listLimit).compactMap { item in
            guard let id = item["strID"] as? String, let name = (item["strName"] as? String).flatMap(plainText) else {
                return nil
            }
            let unlocked = (item["rtUnlocked"] as? Double).flatMap { $0 > 0 ? Date(timeIntervalSince1970: $0) : nil }
            return SteamAchievement(
                id: id, name: name, detail: (item["strDescription"] as? String).flatMap(plainText) ?? "",
                image: (item["strImage"] as? String).flatMap(imageAddress), unlocked: unlocked,
                percentOfPlayers: (item["flAchieved"] as? Double).flatMap { (0...100).contains($0) ? $0 : nil })
        }
    }

    private static func names(_ value: Any?) -> [String] {
        (value as? [[String: Any]])?.compactMap { ($0["strName"] as? String).flatMap(plainText) } ?? []
    }

    private static func imageAddress(_ address: String) -> URL? {
        guard let url = URL(string: address), url.scheme == "https", let host = url.host(), imageHosts.contains(host)
        else {
            return nil
        }
        return url
    }

    static func plainText(_ text: String) -> String? {
        let withoutTags = text.replacingOccurrences(of: #"\[[^\]]*\]|<[^>]*>"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: "&quot;", with: "\"").replacingOccurrences(of: "&amp;", with: "&")
        let words = withoutTags.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard !words.isEmpty else {
            return nil
        }
        guard words.count > summaryLength else {
            return words
        }
        return String(words.prefix(summaryLength)).trimmingCharacters(in: .whitespaces) + "…"
    }

    private static func contents(of file: URL) -> Data? {
        guard let size = (try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize, size <= maximumFileBytes else {
            return nil
        }
        return try? Data(contentsOf: file)
    }
}
