import CoreModels
import Foundation
import PrefixKit
import Synchronization
import Testing

final class TickingClock: Sendable {
    private let time = Mutex(Date(timeIntervalSince1970: 1_800_000_000))

    func next() -> Date {
        time.withLock { now in
            now += 60
            return now
        }
    }
}

struct PrefixBackupTests {
    private let root: URL
    private let clock = TickingClock()
    private let runtime = FakeRuntime()
    private let game = GameID("example-game")

    init() throws {
        root = FileManager.default.temporaryDirectory.appending(path: "PrefixBackupTests-\(UUID().uuidString)")
    }

    private func makeManager() -> PrefixManager {
        PrefixManager(root: root, now: clock.next)
    }

    private func preparedManager() async throws -> (PrefixManager, URL) {
        let manager = makeManager()
        let wineprefix = try await manager.createPrefix(for: game, runtime: runtime, runtimeVersion: "11.0").wineprefix
        try write("original", to: "user.reg", in: wineprefix)
        return (manager, wineprefix)
    }

    private func write(_ text: String, to name: String, in folder: URL) throws {
        try Data(text.utf8).write(to: folder.appending(path: name))
    }

    private func contents(of name: String, in folder: URL) throws -> String {
        try String(contentsOf: folder.appending(path: name), encoding: .utf8)
    }

    @Test func restoresTheSettingsFilesFromABackup() async throws {
        let (manager, wineprefix) = try await preparedManager()
        let backup = try await manager.backUp(game, runtime: runtime)
        try write("changed", to: "user.reg", in: wineprefix)
        let request = try await manager.requestRestore(of: backup, for: game)
        try await manager.restore(confirming: request, runtime: runtime)
        #expect(try contents(of: "user.reg", in: wineprefix) == "original")
    }

    @Test func stopsWindowsProgramsBeforeBackingUpAndRestoring() async throws {
        let (manager, wineprefix) = try await preparedManager()
        let backup = try await manager.backUp(game, runtime: runtime)
        try await manager.restore(confirming: try await manager.requestRestore(of: backup, for: game), runtime: runtime)
        #expect(runtime.terminatedPrefixes == [wineprefix, wineprefix])
    }

    @Test func leavesOtherFilesAlone() async throws {
        let (manager, wineprefix) = try await preparedManager()
        let backup = try await manager.backUp(game, runtime: runtime)
        try write("save game", to: "save.dat", in: wineprefix)
        try await manager.restore(confirming: try await manager.requestRestore(of: backup, for: game), runtime: runtime)
        #expect(try contents(of: "save.dat", in: wineprefix) == "save game")
    }

    @Test func listsBackupsNewestFirst() async throws {
        let (manager, _) = try await preparedManager()
        let first = try await manager.backUp(game, runtime: runtime)
        let second = try await manager.backUp(game, runtime: runtime)
        #expect(try await manager.backups(of: game).map(\.id) == [second.id, first.id])
    }

    @Test func refusesToReuseARestoreConfirmation() async throws {
        let (manager, _) = try await preparedManager()
        let backup = try await manager.backUp(game, runtime: runtime)
        let request = try await manager.requestRestore(of: backup, for: game)
        try await manager.restore(confirming: request, runtime: runtime)
        await #expect(throws: PrefixError.invalidConfirmation) {
            try await manager.restore(confirming: request, runtime: runtime)
        }
    }

    @Test func refusesRestoreRequestsFromAnotherManager() async throws {
        let (manager, _) = try await preparedManager()
        let backup = try await manager.backUp(game, runtime: runtime)
        let request = try await makeManager().requestRestore(of: backup, for: game)
        await #expect(throws: PrefixError.invalidConfirmation) {
            try await manager.restore(confirming: request, runtime: runtime)
        }
    }

    @Test func refusesToRestoreAnotherGamesBackup() async throws {
        let (manager, _) = try await preparedManager()
        let otherGame = GameID("other-game")
        _ = try await manager.createPrefix(for: otherGame, runtime: runtime, runtimeVersion: "11.0")
        let otherBackup = try await manager.backUp(otherGame, runtime: runtime)
        await #expect(throws: PrefixError.backupNotFound(otherBackup.id)) {
            try await manager.requestRestore(of: otherBackup, for: game)
        }
    }

    @Test func refusesToBackUpAGameWithoutAnEnvironment() async {
        await #expect(throws: PrefixError.notFound(game)) {
            try await makeManager().backUp(game, runtime: runtime)
        }
    }

}
