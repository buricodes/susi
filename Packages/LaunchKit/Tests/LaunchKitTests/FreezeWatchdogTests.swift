import CoreModels
import Foundation
import Testing

@testable import LaunchKit

struct FreezeWatchdogTests {
    private let start = ContinuousClock.now

    private func decisions(processorSecondsPerCheck usage: [Double]) -> [FreezeWatchdog.Decision] {
        var watchdog = FreezeWatchdog(startedAt: start)
        var total = 0.0
        return usage.enumerated().map { index, used in
            total += used
            return watchdog.check(processorSeconds: total, at: start + FreezeWatchdog.checkInterval * index)
        }
    }

    @Test func reportsAGameThatStopsUsingTheProcessor() {
        let busy = [Double](repeating: 2, count: 10)
        let idle = [Double](repeating: 0.05, count: 14)
        #expect(decisions(processorSecondsPerCheck: busy + idle).last == .frozen)
    }

    @Test func leavesABusyGameAlone() {
        #expect(!decisions(processorSecondsPerCheck: [Double](repeating: 1, count: 40)).contains(.frozen))
    }

    @Test func waitsForTheStartupPeriodAndAWholeWindow() {
        let results = decisions(processorSecondsPerCheck: [Double](repeating: 0, count: 12))
        #expect(!results.contains(.frozen))
    }

    @Test func recoversWhenTheGameComesBack() {
        let results = decisions(
            processorSecondsPerCheck: [Double](repeating: 0, count: 24) + [Double](repeating: 3, count: 13))
        #expect(results[23] == .frozen)
        #expect(results.last == .responsive)
    }

    @Test func startsAgainWhenAProcessEnds() {
        var watchdog = FreezeWatchdog(startedAt: start)
        for index in 0..<20 {
            _ = watchdog.check(processorSeconds: Double(index * 10), at: start + .seconds(index * 5))
        }
        #expect(watchdog.check(processorSeconds: 1, at: start + .seconds(100)) == .responsive)
    }
}

struct ProcessorTimeTests {
    @Test(arguments: [("0:01.17", 1.17), ("73:21.01", 4401.01), ("1:02:03", 3723.0), ("2-00:00:01", 172_801.0)])
    func readsTheTimesPsPrints(_ text: String, _ seconds: Double) {
        #expect(WindowsProcessList.seconds(in: Substring(text)) == seconds)
    }

    @Test(arguments: ["", "abc", "1:2:3:4", "x-1:00"])
    func refusesAnythingElse(_ text: String) {
        #expect(WindowsProcessList.seconds(in: Substring(text)) == nil)
    }

    @Test func addsTheProcessorTimeToEachProgram() async throws {
        let runner = FakeProcessRunner(processList: "  412   12:30.50 C:\\Games\\Game.exe\n")
        let found = try await WindowsProcessList(runner: runner).programs(runningFrom: [#"C:\Games\"#])
        #expect(found.first?.processorSeconds == 750.5)
    }

    @Test func matchesGamesOnDriveCAndElsewhereOnTheMac() {
        let wineprefix = URL(filePath: "/Prefixes/game/wine")
        #expect(
            WindowsPath.programPrefixes(in: URL(filePath: "/Users/me/Games/Old Game"), wineprefix: wineprefix)
                == [#"Z:\Users\me\Games\Old Game\"#, "/Users/me/Games/Old Game/"])
        #expect(
            WindowsPath.programPrefixes(in: wineprefix.appending(path: "drive_c/Games/X"), wineprefix: wineprefix)
                == [
                    #"C:\Games\X\"#, #"Z:\Prefixes\game\wine\drive_c\Games\X\"#,
                    "/Prefixes/game/wine/drive_c/Games/X/",
                ])
    }
}

struct SetupOrderTests {
    private static func inspection(_ apis: Set<GraphicsAPI>) -> GameInspection {
        GameInspection(engine: nil, graphicsAPIs: apis, needsDotNet: false, needsVisualCPlusPlus: false)
    }

    @Test func triesEveryUsefulBackendInOrder() {
        let all: Set<GraphicsBackend> = [.dxmt, .wined3d, .d3dmetal]
        #expect(
            GameSetupAdvisor.backends(for: Self.inspection([.direct3D11, .direct3D12]), available: all)
                == [.dxmt, .d3dmetal, .wined3d])
        #expect(
            GameSetupAdvisor.backends(for: Self.inspection([.direct3D12]), available: all) == [.d3dmetal, .wined3d])
        #expect(GameSetupAdvisor.backends(for: Self.inspection([.direct3D9]), available: all) == [.wined3d])
        #expect(
            GameSetupAdvisor.backends(for: Self.inspection([]), available: [.dxmt, .wined3d]) == [.dxmt, .wined3d])
    }

    @Test func offersTheNextSetupNotYetTried() {
        let inspection = Self.inspection([.direct3D11])
        let all: Set<GraphicsBackend> = [.dxmt, .wined3d, .d3dmetal]
        #expect(GameSetupAdvisor.nextBackend(for: inspection, available: all, tried: [.dxmt]) == .d3dmetal)
        #expect(GameSetupAdvisor.nextBackend(for: inspection, available: all, tried: [.dxmt, .d3dmetal]) == .wined3d)
        #expect(
            GameSetupAdvisor.nextBackend(for: inspection, available: all, tried: [.dxmt, .d3dmetal, .wined3d]) == nil)
    }

    @Test func asksUnrealGamesOnD3DMetalForDirect3D12UnlessAlreadyChosen() {
        #expect(
            GameSetupAdvisor.launchArguments(["-windowed"], engine: .unreal, backend: .d3dmetal) == [
                "-windowed", "-dx12",
            ])
        #expect(GameSetupAdvisor.launchArguments(["-DX11"], engine: .unreal, backend: .d3dmetal) == ["-DX11"])
        #expect(GameSetupAdvisor.launchArguments([], engine: .unreal, backend: .dxmt).isEmpty)
        #expect(GameSetupAdvisor.launchArguments([], engine: .unity, backend: .d3dmetal).isEmpty)
    }
}
