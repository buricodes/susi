import Foundation
import RuntimeKit

public struct EpicController: Sendable {
    static let requestTimeout = Duration.seconds(60)

    private let runtime: any CompatibilityRuntime
    private let wineprefix: URL
    private let runner: any ProcessRunner

    public init(
        runtime: any CompatibilityRuntime, wineprefix: URL, runner: any ProcessRunner = FoundationProcessRunner()
    ) {
        self.runtime = runtime
        self.wineprefix = wineprefix
        self.runner = runner
    }

    public func requestOpen(_ address: String) async throws {
        let launcher = wineprefix.appending(path: EpicGamesLauncher.setup.clientRelativePath)
        let program = WindowsProgram(
            executable: launcher, arguments: [address], workingDirectory: launcher.deletingLastPathComponent())
        let result = try await runner.run(
            runtime.makeCommand(running: program, prefix: wineprefix), timeout: Self.requestTimeout)
        guard result.exitCode == 0 else {
            throw EpicError.requestRefused(exitCode: result.exitCode)
        }
    }
}
