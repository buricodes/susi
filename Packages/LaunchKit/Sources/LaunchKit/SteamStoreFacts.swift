import Foundation

public struct SteamStoreFacts: Sendable, Equatable {
    public var developers: [String] = []
    public var publishers: [String] = []
    public var franchises: [String] = []
    public var releaseDate: Date?
    public var metacriticScore: Int?
    public var reviewPercentage: Int?
    public var reviewSummary: String?
    public var controllerSupport: String?
    public var genres: [String] = []
    public var features: [String] = []
    public var languageCount = 0

    public init() {}

    static let reviewSummaries = [
        1: "Overwhelmingly Negative", 2: "Very Negative", 3: "Negative", 4: "Mostly Negative", 5: "Mixed",
        6: "Mostly Positive", 7: "Positive", 8: "Very Positive", 9: "Overwhelmingly Positive",
    ]
    static let genreNames = [
        1: "Action", 2: "Strategy", 3: "RPG", 4: "Casual", 9: "Racing", 18: "Sports", 23: "Indie", 25: "Adventure",
        28: "Simulation", 29: "Massively Multiplayer", 37: "Free to Play", 70: "Early Access",
    ]
    static let featureNames: [(Int, String)] = [
        (2, "Single-player"), (1, "Multi-player"), (49, "PvP"), (36, "Online PvP"), (9, "Co-op"),
        (38, "Online co-op"), (24, "Shared/split screen"), (22, "Steam achievements"), (23, "Steam Cloud saves"),
        (28, "Full controller support"), (18, "Partial controller support"), (29, "Trading cards"),
        (30, "Steam Workshop"), (35, "In-app purchases"),
    ]
    static let controllerDescriptions = ["full": "Full controller support", "partial": "Partial controller support"]

    public var isEmpty: Bool {
        self == SteamStoreFacts()
    }
}
