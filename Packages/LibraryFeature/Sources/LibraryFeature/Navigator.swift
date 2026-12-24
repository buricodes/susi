import CoreModels
import Foundation
import Observation
import PrefixKit

@MainActor
@Observable
final class Navigator {
    enum Section {
        case library
        case installed
        case apps
        case developer
        case runtimes
        case diagnostics
        case preferences

        var title: String {
            switch self {
            case .library: "Library"
            case .installed: "Installed"
            case .apps: "Apps"
            case .developer: "Developer"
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

    enum Dialog: Equatable {
        case add(ProgramKind)
        case setUp(ClientSetupDialog.Client)
        case remove(AppModel.PendingRemoval)
        case restore(PrefixManager.RestoreRequest)
        case repair(GameID)
    }

    var section = Section.library
    var openGame: GameID?
    var layout = Layout.icons
    var query = LibraryQuery()
    var dialog: Dialog?
    var isScrolling = false
    var selectedRuntime: URL?
    var selectedLaunch: GameID?

    func show(_ newSection: Section) {
        section = newSection
        openGame = nil
    }

    func open(_ game: GameID, kind: ProgramKind = .game) {
        if kind == .app {
            section = .apps
        } else if section != .developer, section != .installed {
            section = .library
        }
        openGame = game
    }

    func open(_ item: LibraryItem) {
        if case .game(let entry) = item {
            open(entry.id, kind: entry.kind)
        } else {
            open(item.pageID)
        }
    }

    func showLibrary(as newLayout: Layout) {
        layout = newLayout
        show(.library)
    }
}
