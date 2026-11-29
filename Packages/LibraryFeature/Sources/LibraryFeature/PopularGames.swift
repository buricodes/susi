import Foundation

struct PopularGame: Equatable, Identifiable {
    let appID: Int
    let title: String
    let genre: String
    let summary: String
    var isFree = false
    var isOnEpic = false

    var id: Int { appID }

    var steamPage: URL? {
        URL(string: "https://store.steampowered.com/app/\(appID)/")
    }

    var epicSearch: URL? {
        var components = URLComponents(string: "https://store.epicgames.com/browse")
        components?.queryItems = [URLQueryItem(name: "q", value: title)]
        return isOnEpic ? components?.url : nil
    }
}

enum PopularGames {
    static let pageSize = 4
    static let storeFront = URL(string: "https://store.steampowered.com/")
    static let all = [
        PopularGame(
            appID: 1_145_360, title: "Hades", genre: "Roguelike",
            summary: "Fight your way out of the underworld, one escape attempt at a time.", isOnEpic: true),
        PopularGame(
            appID: 413_150, title: "Stardew Valley", genre: "Farming",
            summary: "Take over an old farm, grow crops and get to know the town."),
        PopularGame(
            appID: 367_520, title: "Hollow Knight", genre: "Action",
            summary: "Explore a vast ruined kingdom of insects and heroes."),
        PopularGame(
            appID: 1_086_940, title: "Baldur’s Gate 3", genre: "RPG",
            summary: "A party based role playing game set in the world of Dungeons & Dragons."),
        PopularGame(
            appID: 105_600, title: "Terraria", genre: "Sandbox",
            summary: "Dig, build and fight in a 2D world full of secrets."),
        PopularGame(
            appID: 646_570, title: "Slay the Spire", genre: "Deckbuilder",
            summary: "Build a deck of cards as you climb a tower that changes every run.", isOnEpic: true),
        PopularGame(
            appID: 292_030, title: "The Witcher 3: Wild Hunt", genre: "RPG",
            summary: "A monster hunter searches a war torn open world for his adopted daughter.", isOnEpic: true),
        PopularGame(
            appID: 2_379_780, title: "Balatro", genre: "Deckbuilder",
            summary: "Poker hands, jokers and wild combinations in a roguelike card game."),
        PopularGame(
            appID: 504_230, title: "Celeste", genre: "Platformer",
            summary: "Help Madeline climb a mountain in a precise and heartfelt platformer.", isOnEpic: true),
        PopularGame(
            appID: 632_470, title: "Disco Elysium", genre: "RPG",
            summary: "A detective with no memory solves a murder through conversation.", isOnEpic: true),
        PopularGame(
            appID: 1_794_680, title: "Vampire Survivors", genre: "Action",
            summary: "Survive ever larger waves of monsters as your weapons grow stronger.", isOnEpic: true),
        PopularGame(
            appID: 264_710, title: "Subnautica", genre: "Survival",
            summary: "Crash land on an ocean planet and explore the depths below.", isOnEpic: true),
        PopularGame(
            appID: 620, title: "Portal 2", genre: "Puzzle",
            summary: "Solve physics puzzles with a portal gun inside a testing facility."),
        PopularGame(
            appID: 22_380, title: "Fallout: New Vegas", genre: "RPG",
            summary: "Make your own way through the post nuclear Mojave desert.", isOnEpic: true),
        PopularGame(
            appID: 632_360, title: "Risk of Rain 2", genre: "Roguelike",
            summary: "Fight through an alien planet alone or with friends as enemies grow stronger.",
            isOnEpic: true),
        PopularGame(
            appID: 238_960, title: "Path of Exile", genre: "Action RPG",
            summary: "A dark fantasy action role playing game with deep character building.", isFree: true,
            isOnEpic: true),
    ]

    static func suggestions(excluding owned: Set<Int>) -> [PopularGame] {
        all.filter { !owned.contains($0.appID) }
    }

    static func page(_ index: Int, of games: [PopularGame]) -> [PopularGame] {
        guard !games.isEmpty else {
            return []
        }
        let pages = pageCount(of: games)
        let start = ((index % pages) + pages) % pages * pageSize
        return Array(games[start..<min(start + pageSize, games.count)])
    }

    static func pageCount(of games: [PopularGame]) -> Int {
        max(1, (games.count + pageSize - 1) / pageSize)
    }
}
