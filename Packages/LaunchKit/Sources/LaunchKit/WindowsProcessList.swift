import Foundation
import RuntimeKit

public struct WindowsProcessList: Sendable {
    static let processStatus = URL(filePath: "/bin/ps")
    static let ownProcessesWithCommands = ["-x", "-ww", "-o", "pid=,command="]
    static let timeout = Duration.seconds(10)

    private let runner: any ProcessRunner

    public init(runner: any ProcessRunner = FoundationProcessRunner()) {
        self.runner = runner
    }

    public func processIDs(runningFrom paths: [String]) async throws -> [Int32] {
        let command = ProcessCommand(executable: Self.processStatus, arguments: Self.ownProcessesWithCommands)
        let result = try await runner.run(command, timeout: Self.timeout)
        guard result.exitCode == 0 else {
            throw SteamError.processListUnavailable(exitCode: result.exitCode)
        }
        let wanted = paths.map { $0.lowercased() }
        return result.standardOutput.split(separator: "\n").compactMap { line in
            let trimmed = line.drop { $0 == " " }
            guard let space = trimmed.firstIndex(of: " "), let processID = Int32(trimmed[..<space]) else {
                return nil
            }
            let commandLine = trimmed[space...].lowercased()
            return wanted.contains { commandLine.contains($0) } ? processID : nil
        }
    }
}
