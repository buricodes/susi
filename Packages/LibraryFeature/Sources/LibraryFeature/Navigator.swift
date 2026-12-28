import CoreModels
import Foundation
import LaunchKit
import Observation
import PrefixKit

struct AddingProgram: Equatable {
    let kind: ProgramKind
    var file: URL?
}

extension ProgramKind {
    var section: Navigator.Section {
        switch self {
        case .game: .developer
        case .app: .apps
        }
    }
}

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
        case setUp(ClientSetupDialog.Client)
        case remove(AppModel.PendingRemoval)
        case restore(PrefixManager.RestoreRequest)
        case repair(GameID)
        case report(GameID?)
        case ask(GameID?)
        case review
    }

    var section = Section.library
    var openGame: GameID?
    var adding: AddingProgram?
    var justAdded: GameID?
    var isDroppingFile = false
    var layout = Layout.icons
    var query = LibraryQuery()
    var dialog: Dialog?
    var isScrolling = false
    var tourStep = 0
    var selectedRuntime: URL?
    var selectedLaunch: GameID?

    var openStore: LibraryStore? {
        LibraryStore.allCases.first { $0.launcher == openGame }
    }

    func show(_ newSection: Section) {
        section = newSection
        openGame = nil
        adding = nil
        justAdded = nil
    }

    func startAdding(_ kind: ProgramKind) {
        show(kind.section)
        if kind == .game {
            adding = AddingProgram(kind: kind)
        }
    }

    private var kindToAdd: ProgramKind? {
        adding?.kind ?? (section == .apps && openGame == nil ? .app : nil)
    }

    @discardableResult
    func choose(_ file: URL) -> Bool {
        guard let kindToAdd, DownloadedPrograms.isProgram(file) else {
            return false
        }
        adding = AddingProgram(kind: kindToAdd, file: file)
        return true
    }

    func openAdded(_ program: GameID, kind: ProgramKind) {
        open(program, kind: kind)
        justAdded = program
    }

    func open(_ game: GameID, kind: ProgramKind = .game) {
        if kind == .app {
            section = .apps
        } else if section != .developer, section != .installed {
            section = .library
        }
        openGame = game
        adding = nil
        justAdded = nil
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
