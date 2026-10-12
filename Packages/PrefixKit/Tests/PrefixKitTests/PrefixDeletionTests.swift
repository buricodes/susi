import CoreModels
import Foundation
import PrefixKit
import Testing

struct PrefixDeletionTests {
    private let root: URL
    private let manager: PrefixManager
    private let game = GameID("example-game")

    init() throws {
        root = FileManager.default.temporaryDirectory.appending(path: "PrefixKitTests-\(UUID().uuidString)")
        manager = PrefixManager(root: root)
    }

    @Test func deletesOnlyAfterAConfirmedRequest() async throws {
        _ = try await manager.createPrefix(for: game, runtime: FakeRuntime(), runtimeVersion: "11.0")
        let request = try await manager.requestDeletion(of: game)
        #expect(FileManager.default.fileExists(atPath: request.folder.path))
        try await manager.delete(confirming: request)
        #expect(!FileManager.default.fileExists(atPath: request.folder.path))
        #expect(try await manager.prefix(for: game) == nil)
    }

    @Test func refusesToReuseAConfirmation() async throws {
        _ = try await manager.createPrefix(for: game, runtime: FakeRuntime(), runtimeVersion: "11.0")
        let request = try await manager.requestDeletion(of: game)
        try await manager.delete(confirming: request)
        _ = try await manager.createPrefix(for: game, runtime: FakeRuntime(), runtimeVersion: "11.0")
        await #expect(throws: PrefixError.invalidConfirmation) {
            try await manager.delete(confirming: request)
        }
        #expect(try await manager.prefix(for: game) != nil)
    }

    @Test func refusesRequestsFromAnotherManager() async throws {
        _ = try await manager.createPrefix(for: game, runtime: FakeRuntime(), runtimeVersion: "11.0")
        let request = try await PrefixManager(root: root).requestDeletion(of: game)
        await #expect(throws: PrefixError.invalidConfirmation) {
            try await manager.delete(confirming: request)
        }
    }

    @Test func cannotRequestDeletionOfAMissingPrefix() async {
        await #expect(throws: PrefixError.notFound(game)) {
            try await manager.requestDeletion(of: game)
        }
    }
}
