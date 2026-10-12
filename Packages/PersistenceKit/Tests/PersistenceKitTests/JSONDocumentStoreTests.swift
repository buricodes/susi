import Foundation
import PersistenceKit
import Testing

struct JSONDocumentStoreTests {
    private struct Settings: VersionedDocument, Equatable {
        static let schemaVersion = 1
        var theme: String
    }

    private struct RenamedSettings: VersionedDocument, Equatable {
        private struct VersionOne: Decodable {
            let document: [String: String]
        }

        static let schemaVersion = 2
        var appearance: String

        static func upgrade(from version: Int, fileContents: Data) throws -> RenamedSettings {
            let old = try JSONDecoder().decode(VersionOne.self, from: fileContents)
            return RenamedSettings(appearance: old.document["theme", default: ""])
        }
    }

    private let temporary: TemporaryDirectory
    private let store: JSONDocumentStore

    init() throws {
        temporary = try TemporaryDirectory()
        store = JSONDocumentStore(directory: temporary.url.appending(path: "State"))
    }

    private func writeRaw(_ json: String, named name: String) throws {
        let directory = temporary.url.appending(path: "State")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(json.utf8).write(to: directory.appending(path: "\(name).json"))
    }

    @Test func savesAndLoadsADocument() throws {
        try store.save(Settings(theme: "dark"), named: "settings")
        #expect(try store.load(Settings.self, named: "settings") == Settings(theme: "dark"))
    }

    @Test func returnsNothingForAMissingDocument() throws {
        #expect(try store.load(Settings.self, named: "missing") == nil)
    }

    @Test func recordsTheSchemaVersionInTheFile() throws {
        try store.save(Settings(theme: "dark"), named: "settings")
        let data = try Data(contentsOf: temporary.url.appending(path: "State/settings.json"))
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        #expect(json?["schemaVersion"] as? Int == 1)
    }

    @Test func replacesAnExistingDocument() throws {
        try store.save(Settings(theme: "dark"), named: "settings")
        try store.save(Settings(theme: "light"), named: "settings")
        #expect(try store.load(Settings.self, named: "settings") == Settings(theme: "light"))
    }

    @Test func leavesNoTemporaryFilesBehind() throws {
        try store.save(Settings(theme: "dark"), named: "settings")
        let files = try FileManager.default.contentsOfDirectory(atPath: temporary.url.appending(path: "State").path)
        #expect(files == ["settings.json"])
    }

    @Test func upgradesDocumentsFromOlderVersions() throws {
        try writeRaw(#"{"schemaVersion": 1, "document": {"theme": "dark"}}"#, named: "settings")
        #expect(try store.load(RenamedSettings.self, named: "settings") == RenamedSettings(appearance: "dark"))
    }

    @Test func refusesOlderVersionsWithoutAnUpgrade() throws {
        try writeRaw(#"{"schemaVersion": 0, "document": {"theme": "dark"}}"#, named: "settings")
        #expect(throws: PersistenceError.unsupportedVersion(found: 0, supported: 1)) {
            try store.load(Settings.self, named: "settings")
        }
    }

    @Test func refusesDocumentsFromNewerVersions() throws {
        try writeRaw(#"{"schemaVersion": 99, "document": {}}"#, named: "settings")
        #expect(throws: PersistenceError.unsupportedVersion(found: 99, supported: 1)) {
            try store.load(Settings.self, named: "settings")
        }
    }

    @Test func reportsDamagedFiles() throws {
        try writeRaw("{ not json", named: "settings")
        #expect(throws: PersistenceError.self) {
            try store.load(Settings.self, named: "settings")
        }
    }

    @Test(arguments: ["", "../escape", "a/b", #"a\b"#])
    func rejectsUnsafeNames(name: String) {
        #expect(throws: PersistenceError.unsafeName(name)) {
            try store.save(Settings(theme: "dark"), named: name)
        }
    }

    @Test func explainsNewerVersionsInPlainEnglish() {
        let error = PersistenceError.unsupportedVersion(found: 99, supported: 1)
        #expect(error.userMessage.contains("newer version"))
    }
}
