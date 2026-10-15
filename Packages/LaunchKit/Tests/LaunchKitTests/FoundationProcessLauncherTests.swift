import DiagnosticsKit
import Foundation
import LaunchKit
import RuntimeKit
import Testing

struct FoundationProcessLauncherTests {
    private let folder: URL

    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "LaunchKitTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    private func writers() throws -> (RedactedLogWriter, RedactedLogWriter) {
        (
            try RedactedLogWriter(creating: folder.appending(path: "stdout.log"), redactor: SecretRedactor()),
            try RedactedLogWriter(creating: folder.appending(path: "stderr.log"), redactor: SecretRedactor())
        )
    }

    @Test func streamsOutputIntoTheLog() async throws {
        let (output, errors) = try writers()
        let process = try FoundationProcessLauncher().launch(
            ProcessCommand(executable: URL(filePath: "/bin/echo"), arguments: ["hello", "SECRET"]),
            standardOutput: output, standardError: errors)
        #expect(await process.waitForExit() == .exited(code: 0))
        try await output.finish()
        #expect(try String(contentsOf: folder.appending(path: "stdout.log"), encoding: .utf8) == "hello [REDACTED]\n")
        try FileManager.default.removeItem(at: folder)
    }

    @Test func finishesWhenTheProgramExitsEvenIfItsChildKeepsTheOutputOpen() async throws {
        let (output, errors) = try writers()
        let start = ContinuousClock.now
        let process = try FoundationProcessLauncher().launch(
            ProcessCommand(
                executable: URL(filePath: "/usr/bin/perl"),
                arguments: ["-e", "$| = 1; print qq(parent\\n); exit 0 if fork(); sleep 20"]),
            standardOutput: output, standardError: errors)
        #expect(await process.waitForExit() == .exited(code: 0))
        #expect(ContinuousClock.now - start < .seconds(10))
        try await output.finish()
        #expect(try String(contentsOf: folder.appending(path: "stdout.log"), encoding: .utf8) == "parent\n")
        try FileManager.default.removeItem(at: folder)
    }

    @Test func terminatesRunningProcesses() async throws {
        let (output, errors) = try writers()
        let process = try FoundationProcessLauncher().launch(
            ProcessCommand(executable: URL(filePath: "/bin/sleep"), arguments: ["30"]), standardOutput: output,
            standardError: errors)
        process.terminate()
        #expect(await process.waitForExit() == .killed(signal: 15))
        try FileManager.default.removeItem(at: folder)
    }
}
