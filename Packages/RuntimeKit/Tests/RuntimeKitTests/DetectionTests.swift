import Foundation
import RuntimeKit
import Testing

struct DetectionTests {
    @Test func findsInstallationsInsideSearchFolders() throws {
        let fixture = try WineInstallationFixture()
        let detector = WineRuntimeDetector(searchFolders: [fixture.root])
        #expect(detector.installations() == [fixture.installation.standardizedFileURL])
    }

    @Test func findsInstallationsInsideAppBundles() throws {
        let fixture = try WineInstallationFixture(layout: "Wine Stable.app/Contents/Resources/wine")
        let detector = WineRuntimeDetector(searchFolders: [fixture.root])
        #expect(detector.installations() == [fixture.installation.standardizedFileURL])
    }

    @Test func ignoresIncompleteInstallationsAndMissingFolders() throws {
        let fixture = try WineInstallationFixture(binaries: ["wine"])
        let detector = WineRuntimeDetector(searchFolders: [fixture.root, fixture.root.appending(path: "missing")])
        #expect(detector.installations().isEmpty)
    }

    @Test func managerChecksEveryDetectedInstallation() async throws {
        let fixture = try WineInstallationFixture()
        let manager = RuntimeManager(detector: WineRuntimeDetector(searchFolders: [fixture.root])) {
            WineRuntime(installation: $0, runner: FakeProcessRunner.healthyWine())
        }
        let statuses = await manager.refresh()
        #expect(statuses.map(\.health) == [.healthy(RuntimeInfo(version: "11.0", architectures: [.intel]))])
    }
}
