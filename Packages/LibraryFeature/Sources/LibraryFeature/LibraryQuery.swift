import CoreModels
import Foundation
import LaunchKit

enum LibraryStore: CaseIterable {
    case steam
    case epic
    case rockstar

    var title: String {
        switch self {
        case .steam: "Steam"
        case .epic: "Epic Games"
        case .rockstar: "Rockstar"
        }
    }

    var launcher: GameID {
        switch self {
        case .steam: SteamClient.gameID
        case .epic: EpicGamesLauncher.gameID
        case .rockstar: RockstarLauncher.gameID
        }
    }
}

enum LibraryShelf {
    case games
    case apps
    case developer
    case stores

    static func of(_ entry: LibraryEntry) -> LibraryShelf {
        if ClientSetup.isClient(entry.id) {
            return .stores
        }
        if entry.kind == .app {
            return .apps
        }
        return entry.steamAppID == nil ? .developer : .games
    }
}

enum LibraryItem: Equatable, Identifiable {
    case game(LibraryEntry)
    case notInstalled(OwnedSteamGame)
    case epic(EpicGame)

    var id: String {
        switch self {
        case .game(let entry): entry.id.rawValue
        case .notInstalled(let game): "steam-app-\(game.appID)"
        case .epic(let game): "epic-app-\(game.appName)"
        }
    }

    var name: String {
        switch self {
        case .game(let entry): entry.displayName
        case .notInstalled(let game): game.name
        case .epic(let game): game.title
        }
    }

    static func all(_ entries: [LibraryEntry], notInstalled: [OwnedSteamGame], epic: [EpicGame]) -> [LibraryItem] {
        entries.map(LibraryItem.game) + notInstalled.map(LibraryItem.notInstalled) + epic.map(LibraryItem.epic)
    }

    static func games(_ entries: [LibraryEntry], notInstalled: [OwnedSteamGame], epic: [EpicGame]) -> [LibraryItem] {
        entries.filter { LibraryShelf.of($0) == .games }.map(LibraryItem.game)
            + notInstalled.map(LibraryItem.notInstalled) + epic.map(LibraryItem.epic)
    }

    static func installed(_ entries: [LibraryEntry], epic: [EpicGame]) -> [LibraryItem] {
        entries.filter { LibraryShelf.of($0) == .games }.map(LibraryItem.game)
            + epic.filter(\.isInstalled).map(LibraryItem.epic)
    }

    static func apps(_ entries: [LibraryEntry]) -> [LibraryItem] {
        entries.filter { LibraryShelf.of($0) == .apps }.map(LibraryItem.game)
    }

    static func developer(_ entries: [LibraryEntry]) -> [LibraryItem] {
        entries.filter { LibraryShelf.of($0) == .developer }.map(LibraryItem.game)
    }
}

struct LibraryQuery: Equatable {
    enum Filter: CaseIterable {
        case all
        case steam
        case epic
        case needsAttention

        var title: String {
            switch self {
            case .all: "All"
            case .steam: "Steam"
            case .epic: "Epic Games"
            case .needsAttention: "Needs attention"
            }
        }

        var store: LibraryStore? {
            switch self {
            case .steam: .steam
            case .epic: .epic
            case .all, .needsAttention: nil
            }
        }
    }

    enum Sort: CaseIterable {
        case name
        case status

        var title: String {
            switch self {
            case .name: "Name"
            case .status: "Status"
            }
        }
    }

    var filter = Filter.all
    var sort = Sort.name
    var text = ""

    private var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func store(of entry: LibraryEntry) -> LibraryStore? {
        if entry.steamAppID != nil {
            return .steam
        }
        return LibraryStore.allCases.first { $0.launcher == entry.id }
    }

    static func matches(_ filter: Filter, _ item: LibraryItem, kind: (GameID) -> GameActivity.Kind) -> Bool {
        switch (filter, item) {
        case (.all, _): true
        case (.steam, .game(let entry)): store(of: entry) == .steam
        case (.steam, .notInstalled): true
        case (.epic, .game(let entry)): store(of: entry) == .epic
        case (.epic, .epic): true
        case (.needsAttention, .game(let entry)): kind(entry.id) == .bad
        case (.steam, .epic), (.epic, .notInstalled), (.needsAttention, .notInstalled), (.needsAttention, .epic):
            false
        }
    }

    func apply(to items: [LibraryItem], kind: (GameID) -> GameActivity.Kind) -> [LibraryItem] {
        let text = trimmedText
        let shown = items.filter {
            Self.matches(filter, $0, kind: kind) && (text.isEmpty || $0.name.localizedCaseInsensitiveContains(text))
        }
        return shown.sorted { first, second in
            let firstStatus = Self.status(of: first, kind: kind)
            let secondStatus = Self.status(of: second, kind: kind)
            if sort == .status, firstStatus != secondStatus {
                guard let firstStatus, let secondStatus else {
                    return secondStatus == nil
                }
                return firstStatus < secondStatus
            }
            return first.name.localizedStandardCompare(second.name) == .orderedAscending
        }
    }

    private static func status(of item: LibraryItem, kind: (GameID) -> GameActivity.Kind) -> GameActivity.Kind? {
        guard case .game(let entry) = item else {
            return nil
        }
        return kind(entry.id)
    }
}
