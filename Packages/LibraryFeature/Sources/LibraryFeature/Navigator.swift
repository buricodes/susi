import CoreModels
import Foundation
import Observation
import PrefixKit

@MainActor
@Observable
final class Navigator {
    enum Section {
        case library
        case runtimes
        case diagnostics
        case preferences

        var title: String {
            switch self {
            case .library: "Games"
            case .runtimes: "Wine Runtimes"
            case .diagnostics: "Diagnostics"
            case .preferences: "Preferences"
            }
        }
    }

    enum Layout {
        case icons
        case list
    }

    enum GameTab: CaseIterable {
        case general
        case graphics
        case windows
        case whatWorked
        case files

        var title: String {
            switch self {
            case .general: "General"
            case .graphics: "Graphics"
            case .windows: "Windows"
            case .whatWorked: "What Worked"
            case .files: "Files"
            }
        }
    }

    enum Dialog: Equatable {
        case addGame
        case setUp(ClientSetupDialog.Client)
        case remove(AppModel.PendingRemoval)
        case restore(PrefixManager.RestoreRequest)
        case repair(GameID)
    }

    enum Menu: CaseIterable {
        case file
        case view
        case game
        case help

        var title: String {
            switch self {
            case .file: "File"
            case .view: "View"
            case .game: "Game"
            case .help: "Help"
            }
        }
    }

    var section = Section.library
    var openGame: GameID?
    var tab = GameTab.general
    var layout = Layout.icons
    var query = LibraryQuery()
    var dialog: Dialog?
    var openMenu: Menu?
    var menuFrames: [Menu: CGRect] = [:]
    var selectedRuntime: URL?
    var selectedLaunch: GameID?

    func show(_ newSection: Section) {
        section = newSection
        openGame = nil
        openMenu = nil
    }

    func open(_ game: GameID) {
        section = .library
        openGame = game
        tab = .general
        openMenu = nil
    }

    func showLibrary(as newLayout: Layout) {
        layout = newLayout
        show(.library)
    }
}
