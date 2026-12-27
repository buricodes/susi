import CoreModels
import Foundation
import PrefixKit

extension AppModel {
    public func backups(of game: GameID) async -> [PrefixBackup] {
        do {
            return try await prefixes.backups(of: game)
        } catch PrefixError.notFound {
            return []
        } catch {
            report(error)
            return []
        }
    }

    public func backUp(_ game: GameID) async {
        await whileBusy(game, as: .backingUp) {
            _ = try await self.prefixes.backUp(game, runtime: try await self.healthyRuntime(for: game))
        }
    }

    public func prepareRestore(of backup: PrefixBackup, for game: GameID) async -> PrefixManager.RestoreRequest? {
        do {
            return try await prefixes.requestRestore(of: backup, for: game)
        } catch {
            report(error)
            return nil
        }
    }

    public func confirmRestore(_ request: PrefixManager.RestoreRequest) async {
        await whileBusy(request.game, as: .restoring) {
            try await self.prefixes.restore(
                confirming: request, runtime: try await self.healthyRuntime(for: request.game))
        }
    }

    public func repairEnvironment(of game: GameID) async {
        await whileBusy(game, as: .updatingEnvironment) {
            guard let prefix = try await self.prefixes.prefix(for: game) else {
                throw PrefixError.notFound(game)
            }
            try await self.healthyRuntime(for: game).updatePrefix(at: prefix.wineprefix)
            try PrivateUserFolders.apply(in: prefix.wineprefix)
        }
    }

    private func whileBusy(_ game: GameID, as activity: GameActivity, _ work: () async throws -> Void) async {
        guard !self.activity(of: game).isActive else {
            return
        }
        activities[game] = activity
        defer { activities[game] = .idle }
        do {
            try await work()
        } catch {
            report(error)
        }
    }
}
