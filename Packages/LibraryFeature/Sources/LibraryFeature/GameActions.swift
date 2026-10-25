import AppKit
import CoreModels
import LaunchKit
import UniformTypeIdentifiers

@MainActor
struct GameActions {
    let model: AppModel
    let navigator: Navigator

    func hasLogs(_ game: GameID) -> Bool {
        model.lastLaunches[game] != nil
    }

    func showLogs(_ game: GameID) {
        if let logs = model.lastLaunches[game]?.logs {
            NSWorkspace.shared.activateFileViewerSelecting([logs])
        }
    }

    func showSaves(_ game: GameID) {
        Task {
            if let folder = await model.savesFolder(of: game) {
                NSWorkspace.shared.open(folder)
            }
        }
    }

    func exportDiagnostics(of entry: LibraryEntry) async {
        guard let destination = chooseZip(named: "Susi diagnostics - \(entry.displayName).zip") else {
            return
        }
        if await model.exportDiagnostics(of: entry.id, to: destination) {
            NSWorkspace.shared.activateFileViewerSelecting([destination])
        }
    }

    func shareSetup(of entry: LibraryEntry) async {
        guard let destination = chooseZip(named: "Susi setup - \(entry.displayName).zip") else {
            return
        }
        if await model.shareSetup(of: entry.id, to: destination) {
            NSWorkspace.shared.activateFileViewerSelecting([destination])
        }
    }

    func canRemove(_ entry: LibraryEntry) -> Bool {
        entry.steamAppID == nil && !model.activity(of: entry.id).isActive
    }

    func askToRemove(_ game: GameID) {
        Task {
            if let removal = await model.prepareRemoval(of: game) {
                navigator.dialog = .remove(removal)
            }
        }
    }

    func playOrStop(_ game: GameID) {
        if model.activity(of: game) == .running {
            model.stop(game)
        } else {
            model.play(game)
        }
    }

    private func chooseZip(named name: String) -> URL? {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = name
        panel.allowedContentTypes = [.zip]
        return panel.runModal() == .OK ? panel.url : nil
    }
}
