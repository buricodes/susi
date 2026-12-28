import AppKit
import CryptoKit
import UpdateKit

public struct AppUpdater: Sendable {
    public typealias Restart = @MainActor @Sendable (URL) async throws -> Void

    static let publicKeyName = "SusiUpdatePublicKey"
    static let versionName = "CFBundleShortVersionString"

    let current: AppVersion
    let app: URL
    let source: ReleaseSource
    let restart: Restart

    init(current: AppVersion, app: URL, source: ReleaseSource, restart: @escaping Restart = AppUpdater.reopen) {
        self.current = current
        self.app = app
        self.source = source
        self.restart = restart
    }

    public init?(bundle: Bundle, environment: AppEnvironment) {
        guard let version = (bundle.infoDictionary?[Self.versionName] as? String).flatMap(AppVersion.init),
            let encodedKey = bundle.infoDictionary?[Self.publicKeyName] as? String,
            let rawKey = Data(base64Encoded: encodedKey),
            let key = try? Curve25519.Signing.PublicKey(rawRepresentation: rawKey)
        else {
            return nil
        }
        self.init(
            current: version, app: bundle.bundleURL,
            source: ReleaseSource(publicKey: key, folder: environment.downloadsFolder))
    }

    func newest() async throws -> AppUpdate? {
        try await source.update(
            newerThan: current, macOS: ProcessInfo.processInfo.operatingSystemVersion.majorVersion)
    }

    func install(_ update: AppUpdate) async throws {
        try await UpdateInstaller(source: source).install(update, replacing: app)
    }

    @MainActor
    static func reopen(_ app: URL) async throws {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        _ = try await NSWorkspace.shared.openApplication(at: app, configuration: configuration)
        NSApplication.shared.terminate(nil)
    }
}
