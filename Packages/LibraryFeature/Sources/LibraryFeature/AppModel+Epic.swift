import CoreModels
import Foundation
import LaunchKit

extension AppModel {
    public func findEpicGames() async {
        guard hasEpicGamesLauncher else {
            epicGames = []
            return
        }
        do {
            guard let wineprefix = try await prefixes.prefix(for: EpicGamesLauncher.gameID)?.wineprefix else {
                return
            }
            epicGames = await Task.detached { EpicLibrary.games(in: wineprefix) }.value
        } catch {
            report(error)
        }
    }

    public func playEpicGame(_ game: EpicGame) {
        openInEpic(game.launchAddress)
    }

    public func installEpicGame(_ game: EpicGame) {
        openInEpic(game.installAddress)
    }

    private func openInEpic(_ address: String) {
        guard let launcher = entries.first(where: { $0.id == EpicGamesLauncher.gameID }) else {
            report(EpicError.notSetUp)
            return
        }
        guard !activity(of: launcher.id).isActive else {
            Task {
                do {
                    guard let prefix = try await prefixes.prefix(for: launcher.id) else {
                        throw EpicError.notSetUp
                    }
                    let runtime = try await healthyRuntime(for: launcher.id)
                    try await EpicController(runtime: runtime, wineprefix: prefix.wineprefix).requestOpen(address)
                } catch {
                    report(error)
                }
            }
            return
        }
        var session = launcher
        session.arguments += [address]
        activities[launcher.id] = .preparing
        Task { await run(session) }
    }
}
