import CoreModels
import Foundation
import LaunchKit

enum LibraryItem: Equatable, Identifiable {
    case game(LibraryEntry)
    case notInstalled(OwnedSteamGame)

    var id: String {
        switch self {
        case .game(let entry): entry.id.rawValue
        case .notInstalled(let game): "steam-app-\(game.appID)"
        }
    }

    var name: String {
        switch self {
        case .game(let entry): entry.displayName
        case .notInstalled(let game): game.name
        }
    }

    static func all(_ entries: [LibraryEntry], notInstalled: [OwnedSteamGame]) -> [LibraryItem] {
        entries.map(LibraryItem.game) + notInstalled.map(LibraryItem.notInstalled)
    }
}

struct LibraryQuery: Equatable {
    enum Filter: CaseIterable {
        case all
        case steam
        case other
        case needsAttention

        var title: String {
            switch self {
            case .all: "All"
            case .steam: "Steam"
            case .other: "Other"
            case .needsAttention: "Needs attention"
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

    var isNarrowed: Bool {
        filter != .all || !trimmedText.isEmpty
    }

    private var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func isSteam(_ entry: LibraryEntry) -> Bool {
        entry.steamAppID != nil || entry.id == SteamClient.gameID
    }

    static func matches(_ filter: Filter, _ item: LibraryItem, kind: (GameID) -> GameActivity.Kind) -> Bool {
        switch item {
        case .game(let entry):
            switch filter {
            case .all: true
            case .steam: isSteam(entry)
            case .other: !isSteam(entry)
            case .needsAttention: kind(entry.id) == .bad
            }
        case .notInstalled:
            filter == .all || filter == .steam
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
