import CoreModels
import Foundation
import PersistenceKit
import RuntimeKit

public actor PrefixManager {
    public struct DeletionRequest: Sendable, Equatable {
        public let prefixID: PrefixID
        public let folder: URL
        fileprivate let token: UUID
    }

    static let recordName = "prefix"
    static let wineFolderName = "wine"

    private let root: URL
    private let now: @Sendable () -> Date
    private var pendingDeletions: [UUID: DeletionRequest] = [:]

    public init(root: URL, now: @escaping @Sendable () -> Date = { Date() }) {
        self.root = root
        self.now = now
    }

    public func prefix(for game: GameID) throws -> Prefix? {
        let folder = try folder(for: game)
        let record = try JSONDocumentStore(directory: folder).load(PrefixRecord.self, named: Self.recordName)
        return record.map { Prefix(record: $0, wineprefix: Self.wineprefix(in: folder)) }
    }

    public func ensurePrefix(for game: GameID, runtime: any CompatibilityRuntime, runtimeVersion: String) async throws
        -> Prefix
    {
        guard let existing = try prefix(for: game) else {
            return try await createPrefix(for: game, runtime: runtime, runtimeVersion: runtimeVersion)
        }
        guard existing.record.runtimeID == runtime.id else {
            throw PrefixError.runtimeMismatch(
                prefix: existing.record.id, expected: existing.record.runtimeID, found: runtime.id)
        }
        return existing
    }

    public func createPrefix(for game: GameID, runtime: any CompatibilityRuntime, runtimeVersion: String) async throws
        -> Prefix
    {
        let folder = try folder(for: game)
        let prefixID = PrefixID(game.rawValue)
        guard !FileManager.default.fileExists(atPath: folder.path) else {
            throw PrefixError.alreadyExists(prefixID)
        }
        let wineprefix = Self.wineprefix(in: folder)
        do {
            try FileManager.default.createDirectory(at: wineprefix, withIntermediateDirectories: true)
        } catch {
            throw PrefixError.cannotCreate(path: folder.path, reason: "\(error)")
        }
        do {
            try await runtime.initialisePrefix(at: wineprefix)
            let record = PrefixRecord(
                id: prefixID, gameID: game, runtimeID: runtime.id, createdWithRuntimeVersion: runtimeVersion,
                lastUsedRuntimeVersion: runtimeVersion, createdAt: now())
            try JSONDocumentStore(directory: folder).save(record, named: Self.recordName)
            return Prefix(record: record, wineprefix: wineprefix)
        } catch {
            try? FileManager.default.removeItem(at: folder)
            throw error
        }
    }

    public func recordUse(of game: GameID, runtimeVersion: String) throws {
        guard var record = try prefix(for: game)?.record else {
            throw PrefixError.notFound(game)
        }
        record.lastUsedRuntimeVersion = runtimeVersion
        try JSONDocumentStore(directory: try folder(for: game)).save(record, named: Self.recordName)
    }

    public func requestDeletion(of game: GameID) throws -> DeletionRequest {
        guard let existing = try prefix(for: game) else {
            throw PrefixError.notFound(game)
        }
        let request = DeletionRequest(prefixID: existing.record.id, folder: try folder(for: game), token: UUID())
        pendingDeletions[request.token] = request
        return request
    }

    public func delete(confirming request: DeletionRequest) throws {
        guard pendingDeletions.removeValue(forKey: request.token) == request else {
            throw PrefixError.invalidConfirmation
        }
        do {
            try FileManager.default.removeItem(at: request.folder)
        } catch {
            throw PrefixError.cannotDelete(path: request.folder.path, reason: "\(error)")
        }
    }

    private static func wineprefix(in folder: URL) -> URL {
        folder.appending(path: wineFolderName, directoryHint: .isDirectory)
    }

    private func folder(for game: GameID) throws -> URL {
        guard let component = SafePathComponent(game.rawValue) else {
            throw PrefixError.unsafeIdentifier(game.rawValue)
        }
        return root.appending(path: component.value, directoryHint: .isDirectory)
    }
}
