import CoreModels
import LaunchKit

struct ItemAction {
    let title: String
    let symbol: String
    var isEnabled = true
    let perform: @MainActor () -> Void
}

extension GameActions {
    static let anotherSetupTitle = "Try Another Setup"

    func mainAction(of item: LibraryItem) -> ItemAction {
        if let game = item.gameID {
            switch model.activity(of: game).kind {
            case .busy:
                return ItemAction(title: model.statusTitle(of: game), symbol: "hourglass", isEnabled: false) {}
            case .running where model.isNotResponding(game):
                return ItemAction(title: "Force Quit", symbol: "xmark") { model.stop(game) }
            case .running:
                return ItemAction(title: stopTitle(of: item), symbol: "stop.fill") { model.stop(game) }
            case .bad where model.canTryAnotherSetup(game):
                return ItemAction(title: Self.anotherSetupTitle, symbol: GlassIcon.retry.symbol) {
                    model.tryAnotherSetup(for: game)
                }
            case .bad, .ended, .ready:
                break
            }
        }
        return startAction(of: item)
    }

    func startAction(of item: LibraryItem) -> ItemAction {
        switch item {
        case .game(let entry):
            ItemAction(title: entry.kind.startTitle, symbol: entry.kind.startSymbol) { model.play(entry.id) }
        case .notInstalled(let game):
            downloadAction(of: item)
                ?? ItemAction(title: "Install", symbol: GlassIcon.download.symbol) {
                    model.installSteamGame(game.appID)
                }
        case .epic(let game) where game.isInstalled:
            ItemAction(title: "Play", symbol: "play.fill") { model.playEpicGame(game) }
        case .epic(let game):
            ItemAction(title: "Install", symbol: GlassIcon.download.symbol) { model.installEpicGame(game) }
        }
    }

    private func downloadAction(of item: LibraryItem) -> ItemAction? {
        guard let download = model.download(of: item) else {
            return nil
        }
        return ItemAction(
            title: download.needsAnswer ? "Show Steam" : "Open Steam", symbol: "macwindow",
            isEnabled: download.stage != .openingSteam
        ) { model.showInSteam(download) }
    }

    func status(of item: LibraryItem) -> (title: String, kind: GameActivity.Kind) {
        if let game = item.gameID {
            let kind = model.statusKind(of: game)
            if kind != .ready, kind != .ended {
                return (model.statusTitle(of: game), kind)
            }
        }
        if let download = model.download(of: item) {
            return (download.title, .ready)
        }
        return (item.isInstalled ? "Installed" : "Not installed", .ready)
    }

    private func stopTitle(of item: LibraryItem) -> String {
        if case .game(let entry) = item {
            return entry.kind.stopTitle
        }
        return "Stop"
    }
}
