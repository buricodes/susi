import CoreModels
import Foundation
import LaunchKit

enum Showcase {
    static func selected(_ id: String?, in items: [LibraryItem]) -> LibraryItem? {
        items.first { $0.id == id } ?? items.first
    }

    static func wrapping(from id: String?, in items: [LibraryItem], step: Int) -> LibraryItem? {
        guard !items.isEmpty else {
            return nil
        }
        let index = (items.firstIndex { $0.id == id } ?? 0) + step
        return items[(index % items.count + items.count) % items.count]
    }

    static func neighbour(of id: String?, in items: [LibraryItem], step: Int) -> LibraryItem? {
        guard !items.isEmpty else {
            return nil
        }
        let index = (items.firstIndex { $0.id == id } ?? 0) + step
        return items[min(max(index, 0), items.count - 1)]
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

    var gameID: GameID? {
        switch self {
        case .game(let entry): entry.id
        case .epic(let game): game.gameID
        case .notInstalled: nil
        }
    }

    var pageID: GameID {
        gameID ?? GameID(id)
    }

    var store: LibraryStore? {
        switch self {
        case .game(let entry): LibraryQuery.store(of: entry)
        case .notInstalled: .steam
        case .epic: .epic
        }
    }

    var isInstalled: Bool {
        switch self {
        case .game: true
        case .notInstalled: false
        case .epic(let game): game.isInstalled
        }
    }

    var storePageAppID: Int? {
        if case .epic(let game) = self {
            return SteamTwins.appID(for: game.title)
        }
        return steamAppID
    }

    func pictureAppID(_ kind: SteamArtwork.Kind) -> Int? {
        switch kind {
        case .hero, .logo: storePageAppID
        case .cover, .wide: steamAppID
        }
    }

    func remotePicture(_ kind: SteamArtwork.Kind) -> URL? {
        guard case .epic(let game) = self else {
            return nil
        }
        switch kind {
        case .hero: return (game.banner ?? game.cover).map { EpicLibrary.resized($0, width: 1920, height: 1080) }
        case .wide: return (game.banner ?? game.cover).map { EpicLibrary.resized($0, width: 640, height: 360) }
        case .cover: return game.cover.map { EpicLibrary.resized($0, width: 480, height: 640) }
        case .logo: return nil
        }
    }
}
