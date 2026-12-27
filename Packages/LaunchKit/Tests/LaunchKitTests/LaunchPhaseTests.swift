import Foundation
import LaunchKit
import Synchronization
import Testing

struct LaunchPhaseTests {
    private final class PhaseRecorder: Sendable {
        private let phases = Mutex<[LaunchPhase]>([])

        var recorded: [LaunchPhase] {
            phases.withLock { $0 }
        }

        func record(_ phase: LaunchPhase) {
            phases.withLock { $0.append(phase) }
        }
    }

    private let fixture: LaunchFixture

    init() throws {
        fixture = try LaunchFixture()
    }

    @Test func reportsSettingUpANewEnvironment() async throws {
        let recorder = PhaseRecorder()
        _ = try await fixture.supervisor(launcher: FakeLauncher(.exits(.exited(code: 0)))).launch(try fixture.request())
        {
            recorder.record($0)
        }
        #expect(recorder.recorded == [.creatingEnvironment, .startingGame])
    }

    @Test func updatesAnOutdatedEnvironmentBeforeStartingTheGame() async throws {
        _ = try await fixture.supervisor(launcher: FakeLauncher(.exits(.exited(code: 0)))).launch(try fixture.request())
        let runtime = FakeRuntime(needsUpdate: true)
        let recorder = PhaseRecorder()
        _ = try await fixture.supervisor(runtime: runtime, launcher: FakeLauncher(.exits(.exited(code: 0)))).launch(
            try fixture.request()
        ) { recorder.record($0) }
        #expect(recorder.recorded == [.updatingEnvironment, .startingGame])
        #expect(runtime.updatedPrefixes.map(\.lastPathComponent) == ["wine"])
    }

    @Test func installsMissingWindowsComponentsOnceBeforeStartingTheGame() async throws {
        let runtime = FakeRuntime()
        let recorder = PhaseRecorder()
        let supervisor = fixture.supervisor(runtime: runtime, launcher: FakeLauncher(.exits(.exited(code: 0))))
        _ = try await supervisor.launch(try fixture.request(dependencies: ["vcrun2022"])) { recorder.record($0) }
        _ = try await supervisor.launch(try fixture.request(dependencies: ["vcrun2022"])) { recorder.record($0) }
        #expect(
            recorder.recorded == [.creatingEnvironment, .installingComponent(.vcrun2022), .startingGame, .startingGame])
        #expect(
            runtime.installedComponentFiles[.vcrun2022]?.map(\.lastPathComponent) == [
                "VC_redist.x64.exe", "VC_redist.x86.exe",
            ])
    }

    @Test func explainsAbortsAndCrashes() {
        #expect(LaunchOutcome.exited(code: 3).explanation?.contains("exit code 3") == true)
        #expect(LaunchOutcome.crashed(signal: 11).explanation?.contains("crashed") == true)
        #expect(LaunchOutcome.exited(code: 0).explanation == nil)
    }
}
