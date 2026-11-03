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

    private func launchAndWait(
        _ command: ProcessCommand, standardOutput: RedactedLogWriter, standardError: RedactedLogWriter
    ) async throws -> ProcessExit {
        let process = try FoundationProcessLauncher().launch(
            command, standardOutput: standardOutput, standardError: standardError)
        return await process.waitForExit()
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

    @Test func keepsReadingOutputSoAChildLeftBehindNeverBlocksOnWriting() async throws {
        let (output, errors) = try writers()
        let marker = folder.appending(path: "child-finished")
        let script =
            "exit 0 if fork(); sleep 3; print STDERR qq(x) x 1024 for 1..512; "
            + "open(my $done, q(>), $ARGV[0]); close($done)"
        let exit = try await launchAndWait(
            ProcessCommand(executable: URL(filePath: "/usr/bin/perl"), arguments: ["-e", script, marker.path]),
            standardOutput: output, standardError: errors)
        #expect(exit == .exited(code: 0))
        try await output.finish()
        try await errors.finish()
        let deadline = ContinuousClock.now + .seconds(15)
        while ContinuousClock.now < deadline, !FileManager.default.fileExists(atPath: marker.path) {
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(FileManager.default.fileExists(atPath: marker.path))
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
