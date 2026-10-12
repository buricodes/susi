import Foundation

public protocol ProcessRunner: Sendable {
    func run(_ command: ProcessCommand, timeout: Duration) async throws -> ProcessResult
}

public struct FoundationProcessRunner: ProcessRunner {
    private static let pollInterval = Duration.milliseconds(20)

    public init() {}

    public func run(_ command: ProcessCommand, timeout: Duration) async throws -> ProcessResult {
        let process = Process()
        process.executableURL = command.executable
        process.arguments = command.arguments
        process.environment = ProcessInfo.processInfo.environment.merging(command.environment) { _, new in new }
        process.currentDirectoryURL = command.workingDirectory
        process.standardInput = FileHandle.nullDevice
        let output = Pipe()
        let error = Pipe()
        process.standardOutput = output
        process.standardError = error
        do {
            try process.run()
        } catch {
            throw RuntimeError.cannotStart(path: command.executable.path, reason: "\(error)")
        }
        async let standardOutput = Self.readAll(output.fileHandleForReading)
        async let standardError = Self.readAll(error.fileHandleForReading)
        try await Self.waitForExit(of: process, timeout: timeout, path: command.executable.path)
        return ProcessResult(
            exitCode: process.terminationStatus,
            wasKilledBySignal: process.terminationReason == .uncaughtSignal,
            standardOutput: try await standardOutput,
            standardError: try await standardError)
    }

    private static func waitForExit(of process: Process, timeout: Duration, path: String) async throws {
        let deadline = ContinuousClock.now + timeout
        while process.isRunning {
            guard ContinuousClock.now < deadline else {
                process.terminate()
                throw RuntimeError.timedOut(path: path, timeout: timeout)
            }
            try await Task.sleep(for: pollInterval)
        }
    }

    private static func readAll(_ handle: FileHandle) async throws -> String {
        let data = try await Task.detached { try handle.readToEnd() ?? Data() }.value
        return String(bytes: data, encoding: .utf8) ?? String(bytes: data, encoding: .isoLatin1) ?? ""
    }
}
