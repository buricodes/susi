import Foundation
import RuntimeKit
import Testing

struct PrefixUpdateTests {
    private let fixture: WineInstallationFixture
    private let prefix: URL
    private let runtime: WineRuntime
    private let infModified = Date(timeIntervalSince1970: 1_791_819_645)

    init() throws {
        fixture = try WineInstallationFixture()
        let inf = fixture.installation.appending(path: "share/wine/wine.inf")
        try FileManager.default.createDirectory(at: inf.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: inf)
        try FileManager.default.setAttributes([.modificationDate: infModified], ofItemAtPath: inf.path)
        prefix = fixture.root.appending(path: "prefix")
        try FileManager.default.createDirectory(at: prefix, withIntermediateDirectories: true)
        runtime = WineRuntime(installation: fixture.installation, runner: FakeProcessRunner.healthyWine())
    }

    private func recordTimestamp(_ text: String) throws {
        try Data(text.utf8).write(to: prefix.appending(path: ".update-timestamp"))
    }

    @Test func needsNoUpdateWhenTheTimestampMatches() throws {
        try recordTimestamp("1791819645\n")
        #expect(runtime.prefixNeedsUpdate(prefix) == false)
    }

    @Test func needsAnUpdateWhenAnotherWineBuildMadeThePrefix() throws {
        try recordTimestamp("1700000000\n")
        #expect(runtime.prefixNeedsUpdate(prefix))
    }

    @Test func needsAnUpdateWhenTheTimestampIsMissing() {
        #expect(runtime.prefixNeedsUpdate(prefix))
    }

    @Test func respectsDisabledUpdates() throws {
        try recordTimestamp("disable\n")
        #expect(runtime.prefixNeedsUpdate(prefix) == false)
    }
}
