import CoreModels
import CryptoKit
import Foundation
import Testing
import UpdateKit

@testable import LibraryFeature

@MainActor
@Suite("Updates")
struct UpdateTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "UpdateTests-\(UUID().uuidString)")
    private let key = Curve25519.Signing.PrivateKey()

    private var environment: AppEnvironment {
        AppEnvironment(
            supportFolder: root.appending(path: "Support"), homeFolder: root.appending(path: "Home"),
            userName: "testuser")
    }

    private func model(offering version: String, signedBy signer: Curve25519.Signing.PrivateKey? = nil) throws
        -> AppModel
    {
        let current = try #require(AppVersion("0.2.1"))
        let offered = try #require(AppVersion(version))
        let served = root.appending(path: "Served")
        try FileManager.default.createDirectory(at: served, withIntermediateDirectories: true)
        try SignedUpdate(
            version: offered, sha256: String(repeating: "a", count: 64), minimumMacOS: 15, notes: ["Faster"],
            key: signer ?? key
        ).write(to: served)
        let source = ReleaseSource(publicKey: key.publicKey, folder: root.appending(path: "Downloads")) { url in
            let copy = served.appending(path: UUID().uuidString)
            try FileManager.default.copyItem(at: served.appending(path: url.lastPathComponent), to: copy)
            let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)
            return (copy, try #require(response))
        }
        let updater = AppUpdater(
            current: current, app: root.appending(path: "Susi.app"), source: source,
            restart: { _ in Issue.record("Susi restarted") })
        return AppModel(environment: environment, updater: updater)
    }

    @Test("A newer version is offered and remembered for the next start")
    func offersNewVersion() async throws {
        let model = try model(offering: "0.3.0")
        #expect(model.isUpdateCheckDue())

        await model.checkForUpdates()

        #expect(model.updates.available?.version.description == "0.3.0")
        #expect(!model.isUpdateCheckDue())
        #expect(model.problem == nil)
        let restarted = try self.model(offering: "0.3.0")
        await restarted.load()
        #expect(restarted.settings.hasWaitingUpdate)
    }

    @Test("With nothing new, Susi asks again after a day")
    func asksOnceADay() async throws {
        let model = try model(offering: "0.2.1")

        await model.checkForUpdates()

        #expect(model.updates.available == nil)
        #expect(!model.isUpdateCheckDue(at: .now.addingTimeInterval(23 * 60 * 60)))
        #expect(model.isUpdateCheckDue(at: .now.addingTimeInterval(25 * 60 * 60)))
    }

    @Test("The daily check can be turned off")
    func canBeTurnedOff() throws {
        let model = try model(offering: "0.3.0")

        model.setChecksForUpdates(false)

        #expect(!model.isUpdateCheckDue())
    }

    @Test("An update signed by someone else is refused")
    func refusesOtherSigner() async throws {
        let model = try model(offering: "0.3.0", signedBy: Curve25519.Signing.PrivateKey())

        await model.checkForUpdates()

        #expect(model.updates.available == nil)
        #expect(model.problem?.contains("genuine") == true)
        #expect(model.settings.lastUpdateCheck == nil)
    }

    @Test("Susi does not update while a game runs")
    func waitsForGames() async throws {
        let model = try model(offering: "0.3.0")
        await model.checkForUpdates()
        model.activities[GameID("example")] = .running

        await model.installUpdate()

        #expect(model.problem == AppModel.busyMessage)
        #expect(model.updates.stage == .idle)
    }

    @Test("A failed update explains itself and does not restart Susi")
    func failedUpdate() async throws {
        let model = try model(offering: "0.3.0")
        await model.checkForUpdates()

        await model.installUpdate()

        #expect(model.problem != nil)
        #expect(model.updates.available != nil)
        #expect(model.updates.stage == .idle)
    }

    @Test("A copy without the public key has no updates")
    func needsPublicKey() {
        #expect(AppUpdater(bundle: .main, environment: environment) == nil)
    }
}
