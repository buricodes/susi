import CoreModels
import DiagnosticsKit
import Foundation
import Testing

@testable import LibraryFeature

@MainActor
struct DiagnosticsTests {
    private let root: URL
    private let model: AppModel
    private let game = GameID("example-game")

    init() async {
        root = FileManager.default.temporaryDirectory.appending(path: "LibraryFeatureTests-\(UUID().uuidString)")
        model = AppModel(
            environment: AppEnvironment(
                supportFolder: root.appending(path: "Support"), homeFolder: root.appending(path: "Home"),
                userName: "testuser"))
        await model.load()
        await model.addGame(executable: root.appending(path: "Home/Games/Game.exe"), displayName: "Example Game")
    }

    private func makeLaunch(errors: String) throws -> URL {
        let launch = try LaunchLogDirectory.create(in: model.environment.logsFolder, for: game, at: Date())
        try Data(errors.utf8).write(to: launch.standardError)
        return launch.url
    }

    @Test func attachesLogFindingsToTheLaunch() async throws {
        let logs = try makeLaunch(errors: "err:   CreateSwapChain: cross-process swapchain not supported yet\n")
        await model.finish(game, outcome: .exited(code: 0), logs: logs)
        #expect(model.lastLaunches[game]?.problemCategory == .configurationError)
        #expect(model.lastLaunches[game]?.findings.count == 1)
    }

    @Test func exportsARedactedBundle() async throws {
        _ = try makeLaunch(errors: "loading \(root.path)/Home/Games/Game.exe as testuser\n")
        let archive = root.appending(path: "Export.zip")
        #expect(await model.exportDiagnostics(of: game, to: archive))
        let unpacked = root.appending(path: "Unpacked")
        let unzip = Process()
        unzip.executableURL = URL(filePath: "/usr/bin/ditto")
        unzip.arguments = ["-x", "-k", archive.path, unpacked.path]
        try unzip.run()
        unzip.waitUntilExit()
        let files = FileManager.default.enumerator(atPath: unpacked.path)?.compactMap { $0 as? String } ?? []
        let texts = try files.filter { $0.hasSuffix(".log") || $0.hasSuffix(".json") }.map {
            try String(contentsOf: unpacked.appending(path: $0), encoding: .utf8)
        }
        #expect(texts.contains { $0.contains("loading ~/Games/Game.exe as [USER]") })
        #expect(texts.contains { $0.contains("\"executableName\" : \"Game.exe\"") })
        #expect(texts.contains { $0.contains("\"gameFolder\" : \"file://~/Games/\"") })
        #expect(!texts.contains { $0.contains("testuser") || $0.contains(root.path) })
    }
}
