import CoreModels
import Foundation
import LaunchKit

enum Showcase {
    static func selected(_ id: String?, in items: [LibraryItem]) -> LibraryItem? {
        items.first { $0.id == id } ?? items.first
    }

    static func neighbour(of id: String?, in items: [LibraryItem], step: Int, wraps: Bool = true) -> LibraryItem? {
        guard !items.isEmpty else {
            return nil
        }
        let index = (items.firstIndex { $0.id == id } ?? 0) + step
        guard wraps else {
            return items[min(max(index, 0), items.count - 1)]
        }
        return items[(index % items.count + items.count) % items.count]
    }
}

struct ScrollStepper {
    static let preciseDistance: CGFloat = 60

    private var travelled: CGFloat = 0

    mutating func steps(for delta: CGFloat, isPrecise: Bool) -> Int {
        guard isPrecise else {
            return delta == 0 ? 0 : delta < 0 ? 1 : -1
        }
        travelled += delta
        let steps = Int(travelled / Self.preciseDistance)
        travelled -= CGFloat(steps) * Self.preciseDistance
        return -steps
    }

    mutating func reset() {
        travelled = 0
    }
}

extension LibraryItem {
    var steamAppID: Int? {
        switch self {
        case .game(let entry): entry.steamAppID
        case .notInstalled(let game): game.appID
        case .epic: nil
        }
    }

    var remoteArtwork: URL? {
        switch self {
        case .epic(let game): game.cover
        case .game, .notInstalled: nil
        }
    }

    var gameID: GameID? {
        switch self {
        case .game(let entry): entry.id
        case .epic(let game): game.gameID
        case .notInstalled: nil
        }
    }
}
