import DiagnosticsKit
import Foundation
import Testing

struct RedactedLogWriterTests {
    private struct UppercaseSecretRedactor: Redacting {
        func redact(_ text: String) -> String {
            text.replacingOccurrences(of: "SECRET", with: "[REDACTED]")
        }
    }

    private let temporary: TemporaryDirectory
    private let file: URL

    init() throws {
        temporary = try TemporaryDirectory()
        file = temporary.url.appending(path: "stdout.log")
    }

    private func written(_ chunks: [String], byteLimit: Int = RedactedLogWriter.defaultByteLimit) async throws
        -> String
    {
        let writer = try RedactedLogWriter(creating: file, redactor: UppercaseSecretRedactor(), byteLimit: byteLimit)
        for chunk in chunks {
            try await writer.append(Data(chunk.utf8))
        }
        try await writer.finish()
        return try String(contentsOf: file, encoding: .utf8)
    }

    @Test func redactsCompleteLines() async throws {
        #expect(try await written(["one SECRET\n", "two\n"]) == "one [REDACTED]\ntwo\n")
    }

    @Test func redactsSecretsSplitAcrossChunks() async throws {
        #expect(try await written(["token SEC", "RET end\n"]) == "token [REDACTED] end\n")
    }

    @Test func ignoresOutputThatArrivesAfterFinish() async throws {
        let writer = try RedactedLogWriter(creating: file, redactor: UppercaseSecretRedactor())
        try await writer.append(Data("before\n".utf8))
        try await writer.finish()
        try await writer.append(Data("after\n".utf8))
        try await writer.finish()
        #expect(try String(contentsOf: file, encoding: .utf8) == "before\n")
    }

    @Test func writesAnUnfinishedLastLineOnFinish() async throws {
        #expect(try await written(["no newline SECRET"]) == "no newline [REDACTED]")
    }

    @Test func keepsInvalidUTF8BytesReadable() async throws {
        let writer = try RedactedLogWriter(creating: file, redactor: UppercaseSecretRedactor())
        try await writer.append(Data([0x66, 0xFF, 0x0A]))
        try await writer.finish()
        #expect(try String(contentsOf: file, encoding: .utf8) == "fÿ\n")
    }

    @Test func writesManyLinesFromOneChunk() async throws {
        let lines = (0..<1_000).map { "line \($0) SECRET\n" }
        #expect(
            try await written([lines.joined()]) == lines.joined().replacingOccurrences(of: "SECRET", with: "[REDACTED]")
        )
    }

    @Test func stopsAtTheSizeLimit() async throws {
        let log = try await written(["first line\n", "second line that goes over\n", "third\n"], byteLimit: 20)
        #expect(log == "first line\n[Log stopped here: it reached the 0 MB limit]\n")
    }

    @Test func stopsWhenOneUnfinishedLineGrowsPastTheLimit() async throws {
        let log = try await written([String(repeating: "x", count: 30)], byteLimit: 20)
        #expect(log == "[Log stopped here: it reached the 0 MB limit]\n")
    }
}
