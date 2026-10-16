import Foundation
import RuntimeKit
import Testing

@testable import LaunchKit

struct RealFreezeTests {
    private static let installation = ProcessInfo.processInfo.environment["RUNTIMEKIT_WINE"]
    private static let fixtures = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../../TestFixtures/WindowsPrograms/build").standardizedFileURL
    private static let appearLimit = Duration.seconds(180)
    private static let sampleInterval = Duration.seconds(1)
    private static let samples = 8

    @Test(.enabled(if: installation != nil, "Set RUNTIMEKIT_WINE and run make fixtures first"))
    func callsAnIdleProgramFrozenAndADrawingProgramBusy() async throws {
        let wine = URL(filePath: try #require(Self.installation))
        #expect(try await Self.lastDecision(for: "gui-window.exe", wine: wine) == .frozen)
        #expect(try await Self.lastDecision(for: "d3d11-triangle.exe", wine: wine) == .responsive)
    }

    private static func lastDecision(for program: String, wine: URL) async throws -> FreezeWatchdog.Decision? {
        let wineprefix = FileManager.default.temporaryDirectory.appending(path: "RealFreezeTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: wineprefix) }
        let process = Process()
        process.executableURL = wine.appending(path: "bin/wine")
        process.arguments = [fixtures.appending(path: program).path]
        process.currentDirectoryURL = fixtures
        process.environment = ProcessInfo.processInfo.environment.merging(
            ["WINEPREFIX": wineprefix.path, "WINEDLLOVERRIDES": "d3d11,dxgi=n,b;mscoree,mshtml="]) { _, new in new }
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        defer { stopEverything(in: wineprefix, wine: wine, started: process) }

        let paths = WindowsPath.programPrefixes(in: fixtures, wineprefix: wineprefix)
        let list = WindowsProcessList()
        let clock = ContinuousClock()
        let giveUp = clock.now + appearLimit
        while try await list.programs(runningFrom: paths).isEmpty {
            guard clock.now < giveUp, process.isRunning else {
                Issue.record("\(program) never appeared")
                return nil
            }
            try await Task.sleep(for: .milliseconds(200))
        }
        var watchdog = FreezeWatchdog(startedAt: clock.now, startupGrace: .zero, window: sampleInterval * (samples - 2))
        var decision: FreezeWatchdog.Decision?
        for _ in 0..<samples {
            let programs = try await list.programs(runningFrom: paths)
            guard !programs.isEmpty else {
                break
            }
            decision = watchdog.check(processorSeconds: programs.map(\.processorSeconds).reduce(0, +), at: clock.now)
            try await Task.sleep(for: sampleInterval)
        }
        return decision
    }

    private static func stopEverything(in wineprefix: URL, wine: URL, started process: Process) {
        process.waitUntilExit()
        let server = Process()
        server.executableURL = wine.appending(path: "bin/wineserver")
        server.arguments = ["-k"]
        server.environment = ["WINEPREFIX": wineprefix.path]
        try? server.run()
        server.waitUntilExit()
    }
}
