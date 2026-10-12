import CoreModels
import Foundation
import PrefixKit
import Testing

struct PrefixManagerTests {
    private let root: URL
    private let manager: PrefixManager
    private let game = GameID("example-game")
    private static let created = Date(timeIntervalSince1970: 1_000)

    init() throws {
        root = FileManager.default.temporaryDirectory.appending(path: "PrefixKitTests-\(UUID().uuidString)")
        manager = PrefixManager(root: root) { Self.created }
    }

    @Test func createsAnInitialisedPrefixPerGame() async throws {
        let runtime = FakeRuntime()
        let prefix = try await manager.createPrefix(for: game, runtime: runtime, runtimeVersion: "11.0")
        #expect(prefix.wineprefix == root.appending(path: "example-game/wine", directoryHint: .isDirectory))
        #expect(runtime.initialisedPrefixes == [prefix.wineprefix])
        #expect(FileManager.default.fileExists(atPath: prefix.wineprefix.appending(path: "system.reg").path))
    }

    @Test func recordsTheRuntimeThatCreatedThePrefix() async throws {
        _ = try await manager.createPrefix(for: game, runtime: FakeRuntime(), runtimeVersion: "11.0")
        let record = try #require(try await manager.prefix(for: game)?.record)
        #expect(record.runtimeID == RuntimeID("wine"))
        #expect(record.createdWithRuntimeVersion == "11.0")
        #expect(record.lastUsedRuntimeVersion == "11.0")
        #expect(record.createdAt == Self.created)
    }

    @Test func recordsTheRuntimeVersionLastUsed() async throws {
        _ = try await manager.createPrefix(for: game, runtime: FakeRuntime(), runtimeVersion: "11.0")
        try await manager.recordUse(of: game, runtimeVersion: "11.1")
        let record = try #require(try await manager.prefix(for: game)?.record)
        #expect(record.createdWithRuntimeVersion == "11.0")
        #expect(record.lastUsedRuntimeVersion == "11.1")
    }

    @Test func keepsEachGameInItsOwnFolder() async throws {
        let first = try await manager.createPrefix(
            for: GameID("game-one"), runtime: FakeRuntime(), runtimeVersion: "11.0")
        let second = try await manager.createPrefix(
            for: GameID("game-two"), runtime: FakeRuntime(), runtimeVersion: "11.0")
        #expect(first.wineprefix != second.wineprefix)
        #expect(!first.wineprefix.path.hasPrefix(second.wineprefix.path))
        #expect(!second.wineprefix.path.hasPrefix(first.wineprefix.path))
    }

    @Test func refusesToCreateASecondPrefixForTheSameGame() async throws {
        _ = try await manager.createPrefix(for: game, runtime: FakeRuntime(), runtimeVersion: "11.0")
        await #expect(throws: PrefixError.alreadyExists(PrefixID("example-game"))) {
            try await manager.createPrefix(for: game, runtime: FakeRuntime(), runtimeVersion: "11.0")
        }
    }

    @Test func removesThePartialFolderWhenInitialisationFails() async {
        await #expect(throws: FakeRuntime.InitialisationFailed.self) {
            try await manager.createPrefix(for: game, runtime: FakeRuntime(fails: true), runtimeVersion: "11.0")
        }
        #expect(!FileManager.default.fileExists(atPath: root.appending(path: "example-game").path))
    }

    @Test func ensureReusesAnExistingPrefix() async throws {
        let runtime = FakeRuntime()
        let first = try await manager.ensurePrefix(for: game, runtime: runtime, runtimeVersion: "11.0")
        let second = try await manager.ensurePrefix(for: game, runtime: runtime, runtimeVersion: "11.0")
        #expect(first == second)
        #expect(runtime.initialisedPrefixes.count == 1)
    }

    @Test func ensureRefusesAPrefixFromAnotherRuntime() async throws {
        _ = try await manager.createPrefix(for: game, runtime: FakeRuntime(), runtimeVersion: "11.0")
        await #expect(throws: PrefixError.self) {
            try await manager.ensurePrefix(
                for: game, runtime: FakeRuntime(id: RuntimeID("other")), runtimeVersion: "1.0")
        }
    }

    @Test(arguments: ["", "..", "../escape", "a/b"])
    func rejectsUnsafeGameIdentifiers(identifier: String) async {
        await #expect(throws: PrefixError.unsafeIdentifier(identifier)) {
            try await manager.createPrefix(for: GameID(identifier), runtime: FakeRuntime(), runtimeVersion: "11.0")
        }
    }
}
