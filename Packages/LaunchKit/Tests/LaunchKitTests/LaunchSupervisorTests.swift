import CoreModels
import Foundation
import LaunchKit
import RuntimeKit
import Testing

struct LaunchSupervisorTests {
    private let fixture: LaunchFixture

    init() throws {
        fixture = try LaunchFixture()
    }

    @Test func runsTheGameThroughTheRuntimeInsideItsOwnPrefix() async throws {
        let launcher = FakeLauncher(.exits(.exited(code: 0)))
        _ = try await fixture.supervisor(launcher: launcher).launch(try fixture.request())
        let command = try #require(launcher.commands.first)
        #expect(command.arguments.first?.hasSuffix("/Game/Example/Win64/Game.exe") == true)
        #expect(Array(command.arguments.dropFirst()) == ["-windowed", "SECRET"])
        #expect(command.environment["WINEPREFIX"]?.hasSuffix("/Prefixes/example-game/wine") == true)
        #expect(command.environment["WINEESYNC"] == "1")
        #expect(command.environment["WINEDLLOVERRIDES"] == "d3d11=b;dxgi=n,b")
        #expect(command.workingDirectory?.path.hasSuffix("/Game/Example/Win64") == true)
    }

    @Test func appliesTheProfilesGraphicsSettingsBeforeLaunching() async throws {
        let runtime = FakeRuntime()
        _ = try await fixture.supervisor(runtime: runtime, launcher: FakeLauncher(.exits(.exited(code: 0)))).launch(
            try fixture.request())
        #expect(
            runtime.configuredGraphics == [
                GraphicsConfiguration(defaultBackend: .dxmt, programOverrides: ["launcher.exe": .wined3d])
            ])
    }

    @Test func passesTheDLSSProgramsToTheRuntime() async throws {
        let runtime = FakeRuntime()
        let request = try fixture.request()
        _ = try await fixture.supervisor(runtime: runtime, launcher: FakeLauncher(.exits(.exited(code: 0)))).launch(
            LaunchRequest(
                gameID: request.gameID, profile: request.profile, gameFolder: request.gameFolder,
                dlssPrograms: ["Game.exe"]))
        #expect(runtime.configuredGraphics.map(\.dlssPrograms) == [["Game.exe"]])
    }

    @Test func reportsAGameThatEndsDuringStartup() async throws {
        let start = try await fixture.supervisor(launcher: FakeLauncher(.exits(.exited(code: 3)))).launch(
            try fixture.request())
        guard case .finished(let outcome, _) = start else {
            Issue.record("Expected the launch to finish during startup")
            return
        }
        #expect(outcome == .exited(code: 3))
        #expect(outcome.failureCategory == .unknown)
    }

    @Test func classifiesSignalsAsCrashes() async throws {
        let start = try await fixture.supervisor(launcher: FakeLauncher(.exits(.killed(signal: 11)))).launch(
            try fixture.request())
        #expect(start == .finished(.crashed(signal: 11), logs: try Self.logs(of: start)))
        #expect(LaunchOutcome.crashed(signal: 11).failureCategory == .crash)
    }

    @Test func reportsCrashesOfProgramsTheGameStarted() async throws {
        let launcher = FakeLauncher(
            .exits(.exited(code: 0)), errorOutput: "wine: Unhandled page fault on write access, starting debugger...\n")
        let start = try await fixture.supervisor(launcher: launcher).launch(try fixture.request())
        #expect(start == .finished(.programCrashed, logs: try Self.logs(of: start)))
        #expect(LaunchOutcome.programCrashed.failureCategory == .crash)
    }

    @Test func reportsRunningWithoutClaimingTheGameWorks() async throws {
        let supervisor = fixture.supervisor(launcher: FakeLauncher(.runsUntilTerminated))
        let start = try await supervisor.launch(try fixture.request())
        #expect(start == .running(logs: try Self.logs(of: start)))
        #expect(await supervisor.isRunning(fixture.game))
    }

    @Test func stopsEveryProcessInThePrefix() async throws {
        let runtime = FakeRuntime()
        let supervisor = fixture.supervisor(runtime: runtime, launcher: FakeLauncher(.runsUntilTerminated))
        _ = try await supervisor.launch(try fixture.request())
        #expect(try await supervisor.stop(fixture.game) == .stoppedByUser)
        #expect(runtime.terminatedPrefixes.map(\.lastPathComponent) == ["wine"])
        #expect(await supervisor.isRunning(fixture.game) == false)
    }

    @Test func refusesASecondLaunchWhileRunning() async throws {
        let supervisor = fixture.supervisor(launcher: FakeLauncher(.runsUntilTerminated))
        _ = try await supervisor.launch(try fixture.request())
        await #expect(throws: LaunchError.alreadyRunning(fixture.game)) {
            try await supervisor.launch(try fixture.request())
        }
        _ = try await supervisor.stop(fixture.game)
    }

    @Test func refusesToLaunchWithAnUnhealthyRuntime() async throws {
        let runtime = FakeRuntime(health: .unhealthy(.rosettaMissing))
        let launcher = FakeLauncher(.exits(.exited(code: 0)))
        await #expect(throws: LaunchError.runtimeUnavailable(.rosettaMissing)) {
            try await fixture.supervisor(runtime: runtime, launcher: launcher).launch(try fixture.request())
        }
        #expect(launcher.commands.isEmpty)
        #expect(try await fixture.prefixes.prefix(for: fixture.game) == nil)
    }

    @Test func refusesToLaunchAMissingExecutable() async throws {
        let missing = try LaunchFixture(createExecutable: false)
        let launcher = FakeLauncher(.exits(.exited(code: 0)))
        await #expect(throws: LaunchError.self) {
            try await missing.supervisor(launcher: launcher).launch(try missing.request())
        }
        #expect(launcher.commands.isEmpty)
    }

    static func logs(of start: LaunchStart) throws -> URL {
        switch start {
        case .running(let logs), .finished(_, let logs):
            logs
        }
    }
}
