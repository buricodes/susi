import CoreModels
import Foundation

enum LibraryHighlights {
    static let heroLimit = 6

    static func hero(_ items: [LibraryItem], kind: (GameID) -> GameActivity.Kind) -> [LibraryItem] {
        let sorted = items.filter(\.isInstalled).sorted { first, second in
            let firstRank = rank(first, kind: kind)
            let secondRank = rank(second, kind: kind)
            if firstRank != secondRank {
                return firstRank < secondRank
            }
            if lastPlayed(first) != lastPlayed(second) {
                return lastPlayed(first) > lastPlayed(second)
            }
            return first.name.localizedStandardCompare(second.name) == .orderedAscending
        }
        return Array(sorted.prefix(heroLimit))
    }

    static func readyToInstall(_ items: [LibraryItem], leavingOut downloading: Set<String> = []) -> [LibraryItem] {
        items.filter { !$0.isInstalled && !downloading.contains($0.id) }.sorted {
            ($0.id.hashValue, $0.id) < ($1.id.hashValue, $1.id)
        }
    }

    private static func lastPlayed(_ item: LibraryItem) -> Date {
        if case .game(let entry) = item, let run = entry.goodRun {
            return run.endedAt
        }
        return .distantPast
    }

    private static func rank(_ item: LibraryItem, kind: (GameID) -> GameActivity.Kind) -> Int {
        switch item.gameID.map(kind) {
        case .running: 0
        case .bad: 1
        case .busy: 2
        case .ended, .ready, nil: 3
        }
    }
}
