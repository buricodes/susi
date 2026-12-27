import Darwin
import Foundation
import RuntimeKit

public struct RunningProgram: Sendable, Equatable {
    public let processID: Int32
    public let commandLine: String
    public let processorSeconds: Double
}

public struct WindowsProcessList: Sendable {
    static let processStatus = URL(filePath: "/bin/ps")
    static let ownProcessesWithCommands = ["-x", "-ww", "-o", "pid=,time=,command="]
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
        let wanted = paths.map(Self.normalised)
        return result.standardOutput.split(separator: "\n").compactMap { line in
            let fields = line.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
            guard fields.count == 3, let processID = Int32(fields[0]), let seconds = Self.seconds(in: fields[1]) else {
                return nil
            }
            let commandLine = fields[2].drop { $0 == " " || $0 == "\"" }.lowercased()
            return Self.starts(Self.normalised(commandLine), with: wanted)
                ? RunningProgram(processID: processID, commandLine: commandLine, processorSeconds: seconds) : nil
        }
    }

    public static func isRunning(_ program: RunningProgram, from paths: [String]) -> Bool {
        starts(normalised(program.commandLine), with: paths.map(normalised))
    }

    public func signal(_ signal: Int32, toProgramsFrom paths: [String]) async throws -> Int32? {
        for processID in try await processIDs(runningFrom: paths) where kill(processID, signal) != 0 && errno != ESRCH {
            return errno
        }
        return nil
    }

    static func normalised(_ path: some StringProtocol) -> String {
        path.lowercased().replacingOccurrences(of: "\\", with: "/")
    }

    private static func starts(_ commandLine: String, with paths: [String]) -> Bool {
        paths.contains { commandLine.hasPrefix($0) }
    }

    static func seconds(in time: Substring) -> Double? {
        let parts = time.split(separator: "-", maxSplits: 1)
        let days = parts.count == 2 ? Double(parts[0]) : 0
        let clock = parts.last?.split(separator: ":").map { Double($0) } ?? []
        guard let days, !clock.isEmpty, clock.count <= 3, clock.allSatisfy({ $0 != nil }) else {
            return nil
        }
        return clock.compactMap { $0 }.reduce(0) { $0 * 60 + $1 } + days * 86_400
    }
}
