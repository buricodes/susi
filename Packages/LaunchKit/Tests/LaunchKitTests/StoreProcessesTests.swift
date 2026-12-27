import Foundation
import Testing

@testable import LaunchKit

struct StoreProcessesTests {
    private static let launcher = [#"C:\Program Files\Epic Games\Launcher\Portal\Binaries\Win64\EpicGamesLauncher.exe"#]
    private static let background = [#"C:\Program Files\Epic Games\Launcher\"#, #"C:\Program Files (x86)\Epic Games\"#]
    private static let games = ["hitman": [#"C:\Program Files\Epic Games\HITMAN\"#]]

    private func program(_ commandLine: String, seconds: Double) -> RunningProgram {
        RunningProgram(processID: 1, commandLine: commandLine.lowercased(), processorSeconds: seconds)
    }

    @Test func findsAGameWhoseCommandLineUsesForwardSlashes() {
        let programs = [program("C:/Program Files/Epic Games/HITMAN/Retail/HITMAN.exe -epicapp=Barbet", seconds: 40)]

        let sorted = StoreProcesses.sort(
            programs, launcher: Self.launcher, background: Self.background, games: Self.games)

        #expect(sorted.gameSeconds == ["hitman": 40])
        #expect(!sorted.isLauncherRunning)
    }

    @Test func countsTheLauncherAndItsHelpersAsBackground() {
        let programs = [
            program(#"C:\Program Files\Epic Games\Launcher\Portal\Binaries\Win64\EpicGamesLauncher.exe"#, seconds: 5),
            program(#"C:\Program Files (x86)\Epic Games\Epic Online Services\helper.exe"#, seconds: 3),
            program(#"C:\Program Files\Epic Games\HITMAN\Retail\HITMAN.exe"#, seconds: 100),
        ]

        let sorted = StoreProcesses.sort(
            programs, launcher: Self.launcher, background: Self.background, games: Self.games)

        #expect(sorted.isLauncherRunning)
        #expect(sorted.backgroundSeconds == 8)
        #expect(sorted.gameSeconds == ["hitman": 100])
    }

    @Test func matchesProcessListPathsWithEitherSlash() async throws {
        let runner = FakeProcessRunner(processList: "  9 0:02.00 C:/Games/HITMAN/HITMAN.exe -flag\n")

        let found = try await WindowsProcessList(runner: runner).programs(runningFrom: [#"C:\Games\HITMAN\"#])

        #expect(found.map(\.processID) == [9])
        #expect(found.first?.processorSeconds == 2)
    }
}

struct BackgroundLoadTests {
    private let start = ContinuousClock.now

    private func busy(secondsPerCheck usage: Double, checks: Int) -> [Bool] {
        var load = BackgroundLoad()
        return (0..<checks).map { index in
            load.isBusy(processorSeconds: usage * Double(index), at: start + .seconds(3) * index)
        }
    }

    @Test func reportsAStoreThatKeepsAProcessorCoreBusy() {
        let results = busy(secondsPerCheck: 3, checks: 30)
        #expect(!results.prefix(20).contains(true))
        #expect(results.last == true)
    }

    @Test func leavesAQuietStoreAlone() {
        #expect(!busy(secondsPerCheck: 0.3, checks: 40).contains(true))
    }
}
