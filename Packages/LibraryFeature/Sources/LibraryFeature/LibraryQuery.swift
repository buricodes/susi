import CoreModels
import Foundation
import LaunchKit

struct LibraryQuery: Equatable {
    enum Filter: CaseIterable {
        case all
        case steam
        case other
        case needsAttention

        var title: String {
            switch self {
            case .all: "All games"
            case .steam: "Steam"
            case .other: "Other games"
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

    static func matches(_ filter: Filter, _ entry: LibraryEntry, kind: GameActivity.Kind) -> Bool {
        switch filter {
        case .all: true
        case .steam: isSteam(entry)
        case .other: !isSteam(entry)
        case .needsAttention: kind == .bad
        }
    }

    func apply(to entries: [LibraryEntry], kind: (GameID) -> GameActivity.Kind) -> [LibraryEntry] {
        let text = trimmedText
        let shown = entries.filter {
            Self.matches(filter, $0, kind: kind($0.id))
                && (text.isEmpty || $0.displayName.localizedCaseInsensitiveContains(text))
        }
        return shown.sorted { first, second in
            if sort == .status, kind(first.id) != kind(second.id) {
                return kind(first.id) < kind(second.id)
            }
            return first.displayName.localizedStandardCompare(second.displayName) == .orderedAscending
        }
    }
}
