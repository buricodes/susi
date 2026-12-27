import CoreModels
import Foundation

public struct JSONDocumentStore: Sendable {
    private struct VersionHeader: Decodable {
        let schemaVersion: Int
    }

    private struct Envelope<Document: Codable>: Codable {
        let schemaVersion: Int
        let document: Document
    }

    private let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    public func save<Document: VersionedDocument>(_ document: Document, named name: String) throws {
        let url = try fileURL(named: name)
        let data: Data
        do {
            data = try Self.encoder().encode(Envelope(schemaVersion: Document.schemaVersion, document: document))
        } catch {
            throw PersistenceError.unencodable(name: name, reason: "\(error)")
        }
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
        } catch {
            throw PersistenceError.unwritable(path: url.path, reason: "\(error)")
        }
    }

    public func load<Document: VersionedDocument>(_ type: Document.Type, named name: String) throws -> Document? {
        let url = try fileURL(named: name)
        guard FileManager.default.fileExists(atPath: url.path) else {
            return nil
        }
        let data = try read(url)
        let version = try decode(VersionHeader.self, from: data, at: url).schemaVersion
        if version == Document.schemaVersion {
            return try decode(Envelope<Document>.self, from: data, at: url).document
        }
        if version < Document.schemaVersion {
            return try Document.upgrade(from: version, fileContents: data)
        }
        throw PersistenceError.unsupportedVersion(found: version, supported: Document.schemaVersion)
    }

    private func fileURL(named name: String) throws -> URL {
        guard let component = SafePathComponent(name) else {
            throw PersistenceError.unsafeName(name)
        }
        return directory.appending(path: component.value + ".json")
    }

    private func read(_ url: URL) throws -> Data {
        do {
            return try Data(contentsOf: url)
        } catch {
            throw PersistenceError.unreadable(path: url.path, reason: "\(error)")
        }
    }

    private func decode<Value: Decodable>(_ type: Value.Type, from data: Data, at url: URL) throws -> Value {
        do {
            return try Self.decoder().decode(type, from: data)
        } catch {
            throw PersistenceError.corrupt(path: url.path, reason: "\(error)")
        }
    }

    private static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    private static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
