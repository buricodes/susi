import CoreModels
import Foundation

public struct RuntimeInstaller: Sendable {
    static let archiveTool = URL(filePath: "/usr/bin/tar")
    static let unpackTimeout = Duration.seconds(900)
    static let stagingPrefix = ".installing-"

    private let runner: any ProcessRunner

    public init(runner: any ProcessRunner = FoundationProcessRunner()) {
        self.runner = runner
    }

    public func install(_ archive: URL, as release: RuntimeRelease, into folder: URL) async throws -> URL {
        let destination = folder.appending(path: release.name, directoryHint: .isDirectory)
        guard release.isSafe else {
            throw RuntimeError.runtimeInstallFailed(reason: "\(release.name) is not a safe runtime entry")
        }
        guard !FileManager.default.fileExists(atPath: destination.path) else {
            throw RuntimeError.runtimeInstallFailed(reason: "\(destination.path) already exists")
        }
        let actual = try FileFingerprint.sha256(of: archive)
        guard actual == release.sha256 else {
            throw RuntimeError.runtimeInstallFailed(
                reason: "\(archive.lastPathComponent) has SHA 256 \(actual), expected \(release.sha256)")
        }
        let staging = folder.appending(path: Self.stagingPrefix + UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: staging) }
        do {
            try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
        } catch {
            throw RuntimeError.runtimeInstallFailed(reason: "\(error)")
        }
        try await unpack(archive, into: staging)
        let unpacked = staging.appending(path: release.name, directoryHint: .isDirectory)
        let contents = (try? FileManager.default.contentsOfDirectory(atPath: staging.path)) ?? []
        guard contents == [release.name], WineRuntimeDetector.isWineInstallation(unpacked) else {
            throw RuntimeError.runtimeInstallFailed(
                reason: "the archive does not hold exactly \(release.name)/bin/wine")
        }
        do {
            try FileManager.default.moveItem(at: unpacked, to: destination)
        } catch {
            throw RuntimeError.runtimeInstallFailed(reason: "\(error)")
        }
        return destination
    }

    private func unpack(_ archive: URL, into folder: URL) async throws {
        let command = ProcessCommand(
            executable: Self.archiveTool, arguments: ["-xJf", archive.path, "-C", folder.path])
        let result: ProcessResult
        do {
            result = try await runner.run(command, timeout: Self.unpackTimeout)
        } catch {
            throw RuntimeError.runtimeInstallFailed(reason: "\(error)")
        }
        guard result.exitCode == 0 else {
            throw RuntimeError.runtimeInstallFailed(
                reason: "tar exited with \(result.exitCode): \(result.standardError)")
        }
    }
}
