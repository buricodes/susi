import Foundation
import RuntimeKit

public struct RunningProgram: Sendable, Equatable {
    public let processID: Int32
    public let commandLine: String
}

public struct WindowsProcessList: Sendable {
    static let processStatus = URL(filePath: "/bin/ps")
    static let ownProcessesWithCommands = ["-x", "-ww", "-o", "pid=,command="]
    static let timeout = Duration.seconds(10)

    private let runner: any ProcessRunner

    public init(runner: any ProcessRunner = FoundationProcessRunner()) {
        self.runner = runner
    }

    public func processIDs(runningFrom paths: [String]) async throws -> [Int32] {
        try await programs(runningFrom: paths).map(\.processID)
    }

    public func programs(runningFrom paths: [String]) async throws -> [RunningProgram] {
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
            let commandLine = trimmed[space...].drop { $0 == " " || $0 == "\"" }.lowercased()
            return wanted.contains { commandLine.hasPrefix($0) }
                ? RunningProgram(processID: processID, commandLine: commandLine) : nil
        }
    }
}
