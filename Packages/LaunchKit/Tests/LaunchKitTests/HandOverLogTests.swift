import DiagnosticsKit
import Foundation
import LaunchKit
import RuntimeKit
import Testing

struct HandOverLogTests {
    private struct ScriptLauncher: ProcessLauncher {
        let script: String

        func launch(
            _ command: ProcessCommand, standardOutput: RedactedLogWriter, standardError: RedactedLogWriter
        ) throws -> any RunningProcess {
            try FoundationProcessLauncher().launch(
                ProcessCommand(executable: URL(filePath: "/usr/bin/perl"), arguments: ["-e", script]),
                standardOutput: standardOutput, standardError: standardError)
        }
    }

    @Test func logsProgramsLeftRunningAfterTheLaunchedProgramExits() async throws {
        let fixture = try LaunchFixture()
        let launcher = ScriptLauncher(
            script: "print STDERR qq(parent\\n); exit 0 if fork(); sleep 4; print STDERR qq(child SECRET\\n)")
        let supervisor = fixture.supervisor(launcher: launcher)
        let start = try await supervisor.launch(try fixture.request())
        _ = await supervisor.waitForCompletion(of: fixture.game)
        let log = LaunchLogDirectory(url: try LaunchSupervisorTests.logs(of: start)).standardError
        let deadline = ContinuousClock.now + .seconds(15)
        while ContinuousClock.now < deadline, try !String(contentsOf: log, encoding: .utf8).contains("child") {
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(try String(contentsOf: log, encoding: .utf8) == "parent\nchild [REDACTED]\n")
    }
}
