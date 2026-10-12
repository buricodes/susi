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

    private func written(_ chunks: [String]) async throws -> String {
        let writer = try RedactedLogWriter(creating: file, redactor: UppercaseSecretRedactor())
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

    @Test func writesAnUnfinishedLastLineOnFinish() async throws {
        #expect(try await written(["no newline SECRET"]) == "no newline [REDACTED]")
    }

    @Test func keepsInvalidUTF8BytesReadable() async throws {
        let writer = try RedactedLogWriter(creating: file, redactor: UppercaseSecretRedactor())
        try await writer.append(Data([0x66, 0xFF, 0x0A]))
        try await writer.finish()
        #expect(try String(contentsOf: file, encoding: .utf8) == "fÿ\n")
    }
}
