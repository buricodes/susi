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
        process.environment = ProcessEnvironment.environment(for: command)
        process.currentDirectoryURL = command.workingDirectory
        process.standardInput = FileHandle.nullDevice
        let output = try CapturedOutput(for: command)
        let error = try CapturedOutput(for: command)
        defer {
            output.remove()
            error.remove()
        }
        process.standardOutput = output.handle
        process.standardError = error.handle
        do {
            try process.run()
        } catch {
            throw RuntimeError.cannotStart(path: command.executable.path, reason: "\(error)")
        }
        try await Self.waitForExit(of: process, timeout: timeout, path: command.executable.path)
        return ProcessResult(
            exitCode: process.terminationStatus,
            wasKilledBySignal: process.terminationReason == .uncaughtSignal,
            standardOutput: try output.text(),
            standardError: try error.text())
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
}

private struct CapturedOutput {
    let file: URL
    let handle: FileHandle
    private let path: String

    init(for command: ProcessCommand) throws {
        file = FileManager.default.temporaryDirectory.appending(path: "susi-output-\(UUID().uuidString)")
        path = command.executable.path
        guard FileManager.default.createFile(atPath: file.path, contents: nil, attributes: [.posixPermissions: 0o600])
        else {
            throw RuntimeError.cannotStart(path: path, reason: "Cannot create \(file.path) for its output")
        }
        handle = try FileHandle(forUpdating: file)
    }

    func text() throws -> String {
        try handle.seek(toOffset: 0)
        let data = try handle.readToEnd() ?? Data()
        return String(bytes: data, encoding: .utf8) ?? String(bytes: data, encoding: .isoLatin1) ?? ""
    }

    func remove() {
        try? handle.close()
        try? FileManager.default.removeItem(at: file)
    }
}
