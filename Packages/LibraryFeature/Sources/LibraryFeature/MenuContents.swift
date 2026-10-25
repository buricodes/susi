import SwiftUI

@MainActor
struct MenuContents {
    let model: AppModel
    let navigator: Navigator

    private var actions: GameActions {
        GameActions(model: model, navigator: navigator)
    }

    func items(for menu: Navigator.Menu) -> [RetroMenuItem] {
        switch menu {
        case .file: fileItems
        case .view: viewItems
        case .game: gameItems
        case .help: [RetroMenuItem(label: "Welcome to Susi") { model.showWelcome() }]
        }
    }

    private var fileItems: [RetroMenuItem] {
        var items = [RetroMenuItem(label: "Add Game…", shortcut: "⌘N") { navigator.dialog = .addGame }]
        if model.hasSteam {
            items.append(RetroMenuItem(label: "Look for New Steam Games") { Task { await model.findSteamGames() } })
        } else {
            items.append(RetroMenuItem(label: "Set Up Steam…") { navigator.dialog = .setUp(.steam) })
        }
        if !model.hasRockstarLauncher {
            items.append(
                RetroMenuItem(label: "Set Up Rockstar Games Launcher…") { navigator.dialog = .setUp(.rockstar) })
        }
        if !model.hasEpicGamesLauncher {
            items.append(RetroMenuItem(label: "Set Up Epic Games Launcher…") { navigator.dialog = .setUp(.epic) })
        }
        return items + [.separator, RetroMenuItem(label: "Preferences…") { navigator.show(.preferences) }]
    }

    private var viewItems: [RetroMenuItem] {
        [
            RetroMenuItem(label: "as Icons") { navigator.showLibrary(as: .icons) },
            RetroMenuItem(label: "as List") { navigator.showLibrary(as: .list) },
            .separator,
            RetroMenuItem(label: "Wine Runtimes") { navigator.show(.runtimes) },
            RetroMenuItem(label: "Diagnostics") { navigator.show(.diagnostics) },
        ]
    }

    private var gameItems: [RetroMenuItem] {
        guard let game = navigator.openGame, let entry = model.entries.first(where: { $0.id == game }) else {
            return [RetroMenuItem(label: "Open a game to use these", isEnabled: false)]
        }
        let activity = model.activity(of: game)
        let isBusy = activity.kind == .busy
        return [
            RetroMenuItem(label: activity == .running ? "Stop" : "Play", shortcut: "⌘R", isEnabled: !isBusy) {
                actions.playOrStop(game)
            },
            .separator,
            RetroMenuItem(label: "Show Logs", isEnabled: actions.hasLogs(game)) { actions.showLogs(game) },
            RetroMenuItem(label: "Show Saves") { actions.showSaves(game) },
            RetroMenuItem(label: "Export Diagnostics…") { Task { await actions.exportDiagnostics(of: entry) } },
            .separator,
            RetroMenuItem(label: "Remove from Library…", isEnabled: actions.canRemove(entry)) {
                actions.askToRemove(game)
            },
        ]
    }
}
