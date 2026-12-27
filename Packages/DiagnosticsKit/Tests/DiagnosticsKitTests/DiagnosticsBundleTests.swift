import Foundation
import Testing

@testable import DiagnosticsKit

struct DiagnosticsBundleTests {
    private struct SecretRedactor: Redacting {
        func redact(_ text: String) -> String {
            text.replacingOccurrences(of: "SECRET", with: "[REDACTED]")
        }
    }

    private struct Report: Encodable {
        let note: String
    }

    private let temporary: TemporaryDirectory
    private let logs: URL

    init() throws {
        temporary = try TemporaryDirectory()
        logs = temporary.url.appending(path: "Logs/game")
    }

    private func makeLaunch(_ name: String, files: [String: String]) throws {
        let folder = logs.appending(path: name)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for (file, text) in files {
            try Data(text.utf8).write(to: folder.appending(path: file))
        }
    }

    private func exportedFiles() throws -> [String: String] {
        let archive = temporary.url.appending(path: "Export.zip")
        try DiagnosticsBundle(redactor: SecretRedactor()).write(
            report: Report(note: "report SECRET"), launchesIn: logs, to: archive)
        let unpacked = temporary.url.appending(path: "Unpacked")
        try FileManager.default.createDirectory(at: unpacked, withIntermediateDirectories: true)
        let unzip = Process()
        unzip.executableURL = URL(filePath: "/usr/bin/ditto")
        unzip.arguments = ["-x", "-k", archive.path, unpacked.path]
        try unzip.run()
        unzip.waitUntilExit()
        let root = unpacked.appending(path: "Export")
        let paths = FileManager.default.enumerator(atPath: root.path)?.compactMap { $0 as? String } ?? []
        return Dictionary(
            uniqueKeysWithValues: paths.compactMap { path in
                (try? String(contentsOf: root.appending(path: path), encoding: .utf8)).map { (path, $0) }
            })
    }

    @Test func exportsTheReportAndLaunchLogsRedacted() throws {
        try makeLaunch("20261014-100000-000", files: ["stderr.log": "err SECRET\n", "launch.json": "{}"])
        let files = try exportedFiles()
        #expect(files["20261014-100000-000/stderr.log"] == "err [REDACTED]\n")
        #expect(files["20261014-100000-000/launch.json"] == "{}")
        #expect(files["report.json"]?.contains("report [REDACTED]") == true)
    }

    @Test func leavesOutFilesThatAreNotOnTheList() throws {
        try makeLaunch("20261014-100000-000", files: ["stderr.log": "x", "user.reg": "private"])
        #expect(try exportedFiles().keys.contains("20261014-100000-000/user.reg") == false)
    }

    @Test func keepsOnlyTheLatestLaunches() throws {
        for minute in 0..<7 {
            try makeLaunch("20261014-10\(minute)000-000", files: ["stderr.log": "\(minute)"])
        }
        let launches = Set(try exportedFiles().keys.compactMap { $0.split(separator: "/").first.map(String.init) })
        #expect(launches.subtracting(["report.json"]) == Set((2..<7).map { "20261014-10\($0)000-000" }))
    }

    @Test func shortensLongLogsToTheirStartAndEnd() {
        let log = Data(repeating: UInt8(ascii: "a"), count: DiagnosticsBundle.excerptBytes * 3)
        let excerpt = DiagnosticsBundle.excerpt(of: log)
        #expect(excerpt.count == DiagnosticsBundle.excerptBytes * 2 + DiagnosticsBundle.omissionNote.count)
    }

    @Test func exportsAReportForAGameThatNeverLaunched() throws {
        #expect(try exportedFiles().keys.sorted() == ["report.json"])
    }
}
