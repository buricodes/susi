import Foundation
import RuntimeKit

public struct UpdateInstaller: Sendable {
    static let imageTool = URL(filePath: "/usr/bin/hdiutil")
    static let copyTool = URL(filePath: "/usr/bin/ditto")
    static let signatureTool = URL(filePath: "/usr/bin/codesign")
    static let stagingPrefix = ".susi-update-"
    static let temporaryCopyFolder = "AppTranslocation"
    static let stepTimeout = Duration.seconds(120)

    private let source: ReleaseSource
    private let runner: any ProcessRunner

    public init(source: ReleaseSource, runner: any ProcessRunner = FoundationProcessRunner()) {
        self.source = source
        self.runner = runner
    }

    public static func canReplace(_ app: URL) -> Bool {
        app.pathExtension == "app" && !app.pathComponents.contains(temporaryCopyFolder)
            && FileManager.default.isWritableFile(atPath: app.deletingLastPathComponent().path)
    }

    public func install(_ update: AppUpdate, replacing app: URL) async throws {
        guard Self.canReplace(app) else {
            throw UpdateError.cannotReplace(path: app.path)
        }
        let image = try await source.image(for: update)
        let staging = app.deletingLastPathComponent().appending(
            path: Self.stagingPrefix + UUID().uuidString, directoryHint: .isDirectory)
        defer {
            try? FileManager.default.removeItem(at: staging)
            try? FileManager.default.removeItem(at: image)
        }
        let newApp = try await unpack(image, named: app.lastPathComponent, into: staging)
        try await run(Self.signatureTool, ["--verify", "--deep", "--strict", newApp.path])
        try check(newApp, is: update, for: app)
        try swap(app, with: newApp, keepingOldIn: staging)
    }

    private func unpack(_ image: URL, named name: String, into staging: URL) async throws -> URL {
        let mount = staging.appending(path: "mount", directoryHint: .isDirectory)
        try attempt { try FileManager.default.createDirectory(at: mount, withIntermediateDirectories: true) }
        try await run(
            Self.imageTool, ["attach", "-quiet", "-nobrowse", "-readonly", "-mountpoint", mount.path, image.path])
        let copy = staging.appending(path: name, directoryHint: .isDirectory)
        do {
            try await run(Self.copyTool, [mount.appending(path: "Susi.app").path, copy.path])
        } catch {
            try? await run(Self.imageTool, ["detach", "-quiet", "-force", mount.path])
            throw error
        }
        try await run(Self.imageTool, ["detach", "-quiet", "-force", mount.path])
        return copy
    }

    private func check(_ newApp: URL, is update: AppUpdate, for app: URL) throws {
        let found = Bundle(url: newApp)
        guard let identifier = found?.bundleIdentifier, identifier == Bundle(url: app)?.bundleIdentifier else {
            throw UpdateError.untrusted(reason: "the download holds a different app")
        }
        let version = found?.infoDictionary?["CFBundleShortVersionString"] as? String
        guard version == update.version.description else {
            throw UpdateError.untrusted(reason: "the download is version \(version ?? "unknown")")
        }
    }

    private func swap(_ app: URL, with newApp: URL, keepingOldIn staging: URL) throws {
        let previous = staging.appending(path: "previous.app", directoryHint: .isDirectory)
        try attempt { try FileManager.default.moveItem(at: app, to: previous) }
        do {
            try FileManager.default.moveItem(at: newApp, to: app)
        } catch {
            try attempt { try FileManager.default.moveItem(at: previous, to: app) }
            throw UpdateError.installFailed(reason: "\(error)")
        }
    }

    private func run(_ tool: URL, _ arguments: [String]) async throws {
        let result: ProcessResult
        do {
            result = try await runner.run(
                ProcessCommand(executable: tool, arguments: arguments), timeout: Self.stepTimeout)
        } catch {
            throw UpdateError.installFailed(reason: "\(error)")
        }
        guard result.exitCode == 0 else {
            throw UpdateError.installFailed(
                reason: "\(tool.lastPathComponent) exited with \(result.exitCode): \(result.standardError)")
        }
    }

    private func attempt(_ step: () throws -> Void) throws {
        do {
            try step()
        } catch {
            throw UpdateError.installFailed(reason: "\(error)")
        }
    }
}
