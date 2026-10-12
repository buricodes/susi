import Foundation
import RuntimeKit
import Testing

struct FoundationProcessRunnerTests {
    private let runner = FoundationProcessRunner()

    @Test func capturesStandardOutput() async throws {
        let result = try await runner.run(
            ProcessCommand(executable: URL(filePath: "/bin/echo"), arguments: ["hello", "; not a shell"]),
            timeout: .seconds(5))
        #expect(result == ProcessResult(exitCode: 0, standardOutput: "hello ; not a shell\n"))
    }

    @Test func reportsNonZeroExitCodes() async throws {
        let result = try await runner.run(
            ProcessCommand(executable: URL(filePath: "/usr/bin/false"), arguments: []), timeout: .seconds(5))
        #expect(result.exitCode == 1)
    }

    @Test func passesEnvironmentOverrides() async throws {
        let result = try await runner.run(
            ProcessCommand(
                executable: URL(filePath: "/usr/bin/env"), arguments: [], environment: ["RUNTIMEKIT_TEST": "yes"]),
            timeout: .seconds(5))
        #expect(result.standardOutput.contains("RUNTIMEKIT_TEST=yes"))
    }

    @Test func stopsCommandsThatExceedTheTimeout() async {
        await #expect(throws: RuntimeError.timedOut(path: "/bin/sleep", timeout: .milliseconds(200))) {
            try await runner.run(
                ProcessCommand(executable: URL(filePath: "/bin/sleep"), arguments: ["5"]), timeout: .milliseconds(200))
        }
    }

    @Test func reportsMissingExecutables() async {
        await #expect(throws: RuntimeError.self) {
            try await runner.run(
                ProcessCommand(executable: URL(filePath: "/nonexistent/wine"), arguments: []), timeout: .seconds(5))
        }
    }

    @Test func describesTheHost() {
        let host = HostInfo.current()
        #expect(!host.chip.isEmpty)
        #expect(host.macOSVersion.split(separator: ".").count == 3)
    }
}
