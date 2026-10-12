import Foundation

enum Rosetta {
    static let probe = ProcessCommand(
        executable: URL(filePath: "/usr/bin/arch"), arguments: ["-x86_64", "/usr/bin/true"])
    static let timeout = Duration.seconds(10)

    static func isAvailable(using runner: any ProcessRunner) async throws -> Bool {
        try await runner.run(probe, timeout: timeout).exitCode == 0
    }
}
