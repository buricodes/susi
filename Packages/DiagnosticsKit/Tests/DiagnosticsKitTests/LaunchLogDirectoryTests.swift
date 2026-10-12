import CoreModels
import DiagnosticsKit
import Foundation
import Testing

struct LaunchLogDirectoryTests {
    private let temporary: TemporaryDirectory
    private let epoch = Date(timeIntervalSince1970: 0)

    init() throws {
        temporary = try TemporaryDirectory()
    }

    @Test func createsATimestampedFolderPerGame() throws {
        let directory = try LaunchLogDirectory.create(in: temporary.url, for: GameID("example-game"), at: epoch)
        #expect(directory.url.path.hasSuffix("/example-game/19700101-000000-000"))
        #expect(FileManager.default.fileExists(atPath: directory.url.path))
    }

    @Test func namesTheOutputFiles() throws {
        let directory = try LaunchLogDirectory.create(in: temporary.url, for: GameID("example-game"), at: epoch)
        #expect(directory.standardOutput.lastPathComponent == "stdout.log")
        #expect(directory.standardError.lastPathComponent == "stderr.log")
    }

    @Test(arguments: ["", ".", "..", "../escape", "a/b", #"a\b"#, "a:b", "line\nbreak"])
    func rejectsUnsafeGameIdentifiers(name: String) {
        #expect(throws: DiagnosticsError.unsafeDirectoryName(name)) {
            try LaunchLogDirectory.create(in: temporary.url, for: GameID(name), at: epoch)
        }
    }

    @Test func refusesToReuseAnExistingLaunchFolder() throws {
        _ = try LaunchLogDirectory.create(in: temporary.url, for: GameID("example-game"), at: epoch)
        #expect(throws: DiagnosticsError.self) {
            try LaunchLogDirectory.create(in: temporary.url, for: GameID("example-game"), at: epoch)
        }
    }

    @Test func unsafeNamesAreConfigurationErrors() {
        #expect(DiagnosticsError.unsafeDirectoryName("..").category == .configurationError)
    }
}
