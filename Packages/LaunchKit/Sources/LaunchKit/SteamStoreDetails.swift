import Foundation

public struct SteamRequirements: Sendable, Equatable {
    public let memory: String?
    public let graphics: String?
    public let processor: String?
    public let system: String?
    public let storage: String?

    init(html: String) {
        let entry = /<strong>([^<]*)<\/strong>(.*?)(?:<br>|<\/li>|$)/
        let entries = html.matches(of: entry).compactMap { match -> (String, String)? in
            let label = match.output.1.trimmingCharacters(in: CharacterSet(charactersIn: " *:")).lowercased()
            return SteamGameDetails.plainText(String(match.output.2).replacing(/[®™*]/, with: "")).map { (label, $0) }
        }
        let values = Dictionary(entries, uniquingKeysWith: { first, _ in first })
        memory = values["memory"].map { $0.replacing(" RAM", with: "") }
        graphics = values["graphics"]
        processor = values["processor"]
        system = values["os"]
        storage = (values["storage"] ?? values["hard drive"]).map { $0.replacing(" available space", with: "") }
    }
}

public struct SteamStoreDetails: Sendable, Equatable {
    public enum Controller: Sendable, Equatable {
        case full
        case partial
    }

    public var minimum: SteamRequirements?
    public var recommended: SteamRequirements?
    public var developers: [String] = []
    public var publishers: [String] = []
    public var releaseDate: String?
    public var categories: Set<Int> = []
    public var controller: Controller?
    public var ageRating: Int?
    public var contentNotes: String?
    public var languageCount = 0
    public var spokenLanguageCount = 0
    public var extraAccount: String?

    public init() {}

    static let fullAudioMark = "<strong>*</strong>"
    private static let playedAlone = 2
    private static let coOp = 9
    private static let acrossPlatforms = 27
    private static let playedOnline: Set = [1, 20, 27, 36, 38, 49]
    private static let playStationControllers: Set = [55, 56, 57, 58]

    public var isPlayedAlone: Bool { categories.contains(Self.playedAlone) }
    public var isPlayedOnline: Bool { !categories.isDisjoint(with: Self.playedOnline) }
    public var hasCoOp: Bool { categories.contains(Self.coOp) }
    public var isAcrossPlatforms: Bool { categories.contains(Self.acrossPlatforms) }
    public var takesPlayStationControllers: Bool { !categories.isDisjoint(with: Self.playStationControllers) }

    mutating func readLanguages(_ html: String) {
        let languages = html.prefix(upTo: html.firstRange(of: "<br>")?.lowerBound ?? html.endIndex).split(
            separator: ",")
        languageCount = languages.count
        spokenLanguageCount = languages.count { $0.contains(Self.fullAudioMark) }
    }
}
