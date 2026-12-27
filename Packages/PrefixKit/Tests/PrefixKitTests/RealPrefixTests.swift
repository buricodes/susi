import CoreModels
import Foundation
import PrefixKit
import RuntimeKit
import Testing

struct RealPrefixTests {
    private static let installation = ProcessInfo.processInfo.environment["RUNTIMEKIT_WINE"]

    @Test(.enabled(if: installation != nil, "Set RUNTIMEKIT_WINE to a Wine installation folder to run"))
    func createsARealPrefixWithWine() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "PrefixKitTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let runtime = WineRuntime(installation: URL(filePath: try #require(Self.installation)))
        let prefix = try await PrefixManager(root: root).createPrefix(
            for: GameID("real-prefix-test"), runtime: runtime, runtimeVersion: "11.0")
        #expect(FileManager.default.fileExists(atPath: prefix.wineprefix.appending(path: "drive_c").path))
        #expect(FileManager.default.fileExists(atPath: prefix.wineprefix.appending(path: "system.reg").path))
        #expect(
            FileManager.default.fileExists(
                atPath: prefix.wineprefix.appending(path: "drive_c/windows/Fonts/Arial.ttf").path))
    }

    @Test(.enabled(if: installation != nil, "Set RUNTIMEKIT_WINE to a Wine installation folder to run"))
    func restoresARealPrefixsSettingsExactly() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "PrefixKitTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let runtime = WineRuntime(installation: URL(filePath: try #require(Self.installation)))
        let manager = PrefixManager(root: root)
        let game = GameID("real-backup-test")
        let prefix = try await manager.createPrefix(for: game, runtime: runtime, runtimeVersion: "11.0")
        let settings = runtime.configurationFileNames.map { prefix.wineprefix.appending(path: $0) }
        let original = settings.map { FileManager.default.contents(atPath: $0.path) }
        let backup = try await manager.backUp(game, runtime: runtime)
        try Data("damaged".utf8).write(to: prefix.wineprefix.appending(path: "system.reg"))
        try await manager.restore(confirming: try await manager.requestRestore(of: backup, for: game), runtime: runtime)
        #expect(settings.map { FileManager.default.contents(atPath: $0.path) } == original)
        #expect(!runtime.prefixNeedsUpdate(prefix.wineprefix))
    }
}
