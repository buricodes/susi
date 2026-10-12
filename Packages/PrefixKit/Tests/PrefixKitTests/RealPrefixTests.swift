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
    }
}
