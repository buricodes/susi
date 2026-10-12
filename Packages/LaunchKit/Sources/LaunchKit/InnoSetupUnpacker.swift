import Foundation
import RuntimeKit

public struct InnoSetupUnpacker: Sendable {
    public static let standardLocations = ["/opt/homebrew/bin/innoextract", "/usr/local/bin/innoextract"].map {
        URL(filePath: $0)
    }
    static let applicationComponent = "app"
    static let inspectTimeout = Duration.seconds(60)
    static let unpackTimeout = Duration.seconds(3600)

    private let tool: URL
    private let runner: any ProcessRunner

    public init(tool: URL, runner: any ProcessRunner = FoundationProcessRunner()) {
        self.tool = tool
        self.runner = runner
    }

    public static func installed(runner: any ProcessRunner = FoundationProcessRunner()) -> InnoSetupUnpacker? {
        standardLocations.first { FileManager.default.isExecutableFile(atPath: $0.path) }
            .map { InnoSetupUnpacker(tool: $0, runner: runner) }
    }

    func canUnpack(_ installer: URL) async -> Bool {
        let command = ProcessCommand(executable: tool, arguments: ["--info", installer.path])
        return (try? await runner.run(command, timeout: Self.inspectTimeout).exitCode) == 0
    }

    func unpack(_ installer: URL, into destination: URL, scratch: URL) async throws {
        let command = ProcessCommand(
            executable: tool,
            arguments: [
                "--silent", "--extract", "--include", Self.applicationComponent, "--output-dir", scratch.path,
                installer.path,
            ])
        let result = try await runner.run(command, timeout: Self.unpackTimeout)
        guard result.exitCode == 0 else {
            throw InstallError.unpackingFailed(reason: result.standardError)
        }
        let unpacked = scratch.appending(path: Self.applicationComponent)
        do {
            try FileManager.default.createDirectory(
                at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
            try FileManager.default.moveItem(at: unpacked, to: destination)
        } catch {
            throw InstallError.unpackingFailed(reason: "\(error)")
        }
    }
}
