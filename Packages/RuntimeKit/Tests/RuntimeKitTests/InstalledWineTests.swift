import Foundation
import RuntimeKit
import Testing

struct InstalledWineTests {
    private static let installation = ProcessInfo.processInfo.environment["RUNTIMEKIT_WINE"]

    @Test(.enabled(if: installation != nil, "Set RUNTIMEKIT_WINE to a Wine installation folder to run"))
    func checksARealWineInstallation() async throws {
        let runtime = WineRuntime(installation: URL(filePath: try #require(Self.installation)))
        guard case .healthy(let info) = await runtime.healthCheck() else {
            Issue.record("Wine at \(Self.installation ?? "") is not healthy")
            return
        }
        #expect(!info.version.isEmpty)
        #expect(info.architectures.contains(.intel))
    }
}
