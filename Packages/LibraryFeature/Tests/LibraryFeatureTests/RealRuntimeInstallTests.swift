import CoreModels
import Foundation
import RuntimeKit
import Testing

@testable import LibraryFeature

@MainActor
struct RealRuntimeInstallTests {
    private nonisolated static let archive = ProcessInfo.processInfo.environment["LIBRARYFEATURE_RUNTIME_ARCHIVE"]
    private static let fixture = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../../TestFixtures/WindowsPrograms/build/d3d11-triangle.exe").standardizedFileURL

    @Test(
        .enabled(if: archive != nil, "Set LIBRARYFEATURE_RUNTIME_ARCHIVE to a file made by Scripts/package-runtime.sh"))
    func installsAPackedRuntimeAndRunsAGameWithIt() async throws {
        let archive = URL(filePath: try #require(Self.archive))
        let root = FileManager.default.temporaryDirectory.appending(path: "LibraryFeatureTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let name = String(archive.lastPathComponent.dropLast(".tar.xz".count))
        let release = RuntimeRelease(
            name: name, wineVersion: "11.0", sha256: try FileFingerprint.sha256(of: archive), bytes: 1)
        let model = AppModel(
            environment: AppEnvironment(
                supportFolder: root.appending(path: "Support"), homeFolder: root.appending(path: "Home"),
                userName: "testuser"))
        await model.load()
        #expect(model.needsRuntime)

        model.installRuntime(release, from: archive)
        for _ in 0..<600 where model.runtimeInstall != nil || model.needsRuntime {
            try await Task.sleep(for: .milliseconds(500))
        }
        #expect(model.runtimeInstall == nil)
        #expect(!model.needsRuntime)
        #expect(model.settings.preferredRuntime?.lastPathComponent == name)

        let game = try #require(
            await model.addGame(executable: Self.fixture, displayName: "Triangle"))
        model.play(game.id)
        for _ in 0..<600 where !Self.isDone(model.activity(of: game.id)) {
            try await Task.sleep(for: .milliseconds(500))
        }
        #expect(model.activity(of: game.id) == .finished(.exited(code: 0)))
    }

    private static func isDone(_ activity: GameActivity) -> Bool {
        switch activity {
        case .finished, .failed: true
        default: false
        }
    }
}
