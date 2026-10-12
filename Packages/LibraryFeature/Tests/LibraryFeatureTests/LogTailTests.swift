import Foundation
import Testing

@testable import LibraryFeature

struct LogTailTests {
    @Test func keepsOnlyTheLastLines() async throws {
        let file = FileManager.default.temporaryDirectory.appending(path: "LogTailTests-\(UUID().uuidString).log")
        try Data((1...10).map(String.init).joined(separator: "\n").utf8).write(to: file)
        #expect(await LogTail.lastLines(of: file, count: 3) == "8\n9\n10")
        try FileManager.default.removeItem(at: file)
    }

    @Test func returnsNothingForMissingFiles() async {
        #expect(await LogTail.lastLines(of: URL(filePath: "/nonexistent.log")).isEmpty)
    }
}
