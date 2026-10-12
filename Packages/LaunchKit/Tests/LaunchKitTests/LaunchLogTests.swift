import Foundation
import LaunchKit
import PersistenceKit
import Testing

struct LaunchLogTests {
    private let fixture: LaunchFixture

    init() throws {
        fixture = try LaunchFixture()
    }

    @Test func writesRedactedOutputToTheLaunchLog() async throws {
        let launcher = FakeLauncher(.exits(.exited(code: 0)), output: "using SECRET now\n")
        let start = try await fixture.supervisor(launcher: launcher).launch(try fixture.request())
        let logs = try LaunchSupervisorTests.logs(of: start)
        #expect(try String(contentsOf: logs.appending(path: "stdout.log"), encoding: .utf8) == "using [REDACTED] now\n")
    }

    @Test func recordsTheLaunchAndItsOutcome() async throws {
        let start = try await fixture.supervisor(launcher: FakeLauncher(.exits(.exited(code: 0)))).launch(
            try fixture.request())
        let logs = try LaunchSupervisorTests.logs(of: start)
        let record = try #require(try JSONDocumentStore(directory: logs).load(LaunchRecord.self, named: "launch"))
        #expect(record.outcome == .exited(code: 0))
        #expect(record.endedAt != nil)
        #expect(record.runtimeVersion == "11.0")
        #expect(record.arguments.contains("[REDACTED]"))
        #expect(!record.arguments.contains("SECRET"))
    }
}
