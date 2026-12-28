import CoreModels
import Foundation
import LaunchKit

enum TourTarget: Hashable {
    case wine
    case stores
    case shelf
    case search
    case check
    case play
    case trouble
}

struct TourStep {
    enum Scene {
        case library
        case beforeInstalling
        case installed
        case crashed
    }

    var scene = Scene.library
    var target: TourTarget?
    let title: String
    let text: String

    static let all = [
        TourStep(
            title: "Welcome to Susi",
            text: "Play Windows games on your Mac. Here is where everything is, and what to do first."),
        TourStep(
            target: .wine, title: "Get Wine first",
            text: "Wine is what lets Windows games run on a Mac. Open this page and choose Get Wine. "
                + "You only do it once."),
        TourStep(
            target: .stores, title: "Connect a store",
            text: "Choose the store you buy games from. You sign in in its own window, "
                + "so Susi never sees your password."),
        TourStep(
            target: .shelf, title: "Your games appear here",
            text: "Point at a game and choose Install. Click its picture to read about it first."),
        TourStep(
            target: .search, title: "Find a game quickly",
            text: "Type part of its name. This searches every store you have connected."),
        TourStep(
            scene: .beforeInstalling, target: .check, title: "Check before you download",
            text: "See how much space a game needs. A warning here means it may not work on a Mac."),
        TourStep(
            scene: .installed, target: .play, title: "Press Play",
            text: "Once a game is installed, this starts it. The first start takes longer than the rest."),
        TourStep(
            scene: .crashed, target: .trouble, title: "If a game crashes",
            text: "Start with Try Another Setup. If that does not help, ask an AI or send a report."),
        TourStep(
            title: "Try this one first",
            text: "Supermarket Together is free on Steam and has already run in Susi. "
                + "It is a good way to check everything works."),
    ]
}

enum TourEnding: Equatable {
    case getWine
    case setUpSteam
    case install
    case showGame(GameID)

    static let firstGame = OwnedSteamGame(appID: 2_709_570, name: "Supermarket Together")

    var label: String {
        switch self {
        case .getWine: "Get Wine"
        case .setUpSteam: "Set Up Steam"
        case .install: "Install in Steam"
        case .showGame: "Show the Game"
        }
    }
}

extension AppModel {
    var tourEnding: TourEnding {
        if needsRuntime {
            return .getWine
        }
        guard hasSteam else {
            return .setUpSteam
        }
        return entries.first { $0.steamAppID == TourEnding.firstGame.appID }.map { .showGame($0.id) } ?? .install
    }

    var hasGamesForTour: Bool {
        !needsRuntime && !(uninstalledSteamGames.isEmpty && epicGames.isEmpty)
    }
}

@MainActor
struct TourExamples {
    static let playable = example("tour-installed")
    static let crashed = example("tour-crashed")
    static let warned = OwnedSteamGame(appID: 1_938_090, name: "Call of Duty")

    let library = Self.emptyModel()
    let games = Self.emptyModel()

    init() {
        library.ownedSteamGames = PopularGames.all.map { OwnedSteamGame(appID: $0.appID, name: $0.title) }
        games.entries = [Self.playable, Self.crashed]
        games.activities[Self.crashed.id] = .finished(.programCrashed)
        games.playedFor[Self.crashed.id] = .seconds(120)
    }

    private static func example(_ identifier: String) -> LibraryEntry {
        LibraryEntry(
            id: GameID(identifier), displayName: "Red Dead Redemption 2",
            gameFolder: URL(filePath: "/Games/Red Dead Redemption 2"),
            executableName: "RDR2.exe", arguments: [], steamAppID: 1_174_180)
    }

    private static let folder = FileManager.default.temporaryDirectory.appending(path: "SusiTour")

    private static func emptyModel() -> AppModel {
        AppModel(environment: AppEnvironment(supportFolder: folder, homeFolder: folder, userName: "example"))
    }
}
