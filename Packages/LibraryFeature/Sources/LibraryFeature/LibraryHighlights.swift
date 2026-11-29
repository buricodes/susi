import CoreModels
import Foundation

enum LibraryHighlights {
    static let recentLimit = 4

    static func recent(_ entries: [LibraryEntry], kind: (GameID) -> GameActivity.Kind) -> [LibraryEntry] {
        let played = entries.filter { kind($0.id) != .ready || $0.goodRun != nil }
        let sorted = played.sorted { first, second in
            let firstRank = rank(kind(first.id))
            let secondRank = rank(kind(second.id))
            if firstRank != secondRank {
                return firstRank < secondRank
            }
            return (first.goodRun?.endedAt ?? .distantPast) > (second.goodRun?.endedAt ?? .distantPast)
        }
        return Array(sorted.prefix(recentLimit))
    }

    static func featured(_ entries: [LibraryEntry], kind: (GameID) -> GameActivity.Kind) -> LibraryEntry? {
        recent(entries, kind: kind).first
            ?? entries.min { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
    }

    private static func rank(_ kind: GameActivity.Kind) -> Int {
        switch kind {
        case .running: 0
        case .bad: 1
        case .busy: 2
        case .ended, .ready: 3
        }
    }
}
