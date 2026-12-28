import CoreModels
import Foundation
import LaunchKit

struct GameTrouble: Equatable {
    static let earlyCloseLimit = Duration.seconds(120)
    static let anotherSetupMayHelp = "Another graphics setup may help. Susi can switch to it and start the game again."
    static let steamRestarts = "Steam restarts too."

    let title: String
    let advice: String
    var kind = GameActivity.Kind.bad

    static func ending(_ title: String, after played: Duration?) -> String {
        guard let played else {
            return title
        }
        return "\(title) after \(describe(played))"
    }

    private static func describe(_ duration: Duration) -> String {
        let units: Set<Duration.UnitsFormatStyle.Unit> = duration < .seconds(60) ? [.seconds] : [.hours, .minutes]
        return duration.formatted(.units(allowed: units, width: .wide).locale(Locale(identifier: "en_GB")))
    }
}

extension AppModel {
    func closedEarly(_ game: GameID) -> Bool {
        guard activity(of: game) == .closed, let played = playedFor[game] else {
            return false
        }
        return played < GameTrouble.earlyCloseLimit
    }

    func trouble(of game: GameID) -> GameTrouble? {
        let entry = entries.first { $0.id == game }
        guard !ClientSetup.isClient(game), entry?.kind != .app else {
            return nil
        }
        if isNotResponding(game) {
            let frozen = "The game has hardly used the processor for a minute."
            return GameTrouble(title: "Not responding", advice: advice(frozen, for: entry))
        }
        switch activity(of: game) {
        case .failed(let message, let suggestions):
            return GameTrouble(title: "Could not start", advice: ([message] + suggestions).joined(separator: " "))
        case .finished(.crashed), .finished(.programCrashed):
            return GameTrouble(
                title: GameTrouble.ending("Crashed", after: playedFor[game]), advice: advice(nil, for: entry))
        case .finished(let outcome) where outcome.failureCategory != nil:
            return GameTrouble(
                title: GameTrouble.ending(activity(of: game).title, after: playedFor[game]),
                advice: outcome.explanation ?? "Some games do this when they close normally.")
        case .closed where closedEarly(game):
            return GameTrouble(
                title: GameTrouble.ending("Closed", after: playedFor[game]),
                advice: advice("If it closed by itself, it may have crashed.", for: entry), kind: .ended)
        default:
            return nil
        }
    }

    private func advice(_ reason: String?, for entry: LibraryEntry?) -> String {
        let setup = entry == nil ? nil : GameTrouble.anotherSetupMayHelp
        let steam = entry?.steamAppID == nil ? nil : GameTrouble.steamRestarts
        return [reason, setup, steam].compactMap { $0 }.joined(separator: " ")
    }
}
