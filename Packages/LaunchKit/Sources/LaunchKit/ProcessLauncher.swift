import DiagnosticsKit
import Foundation
import RuntimeKit
import Synchronization

public enum ProcessExit: Sendable, Equatable {
    case exited(code: Int32)
    case killed(signal: Int32)
}

public protocol RunningProcess: Sendable {
    func waitForExit() async -> ProcessExit
    func terminate()
}

public protocol ProcessLauncher: Sendable {
    func launch(_ command: ProcessCommand, standardOutput: RedactedLogWriter, standardError: RedactedLogWriter) throws
        -> any RunningProcess
}

public struct FoundationProcessLauncher: ProcessLauncher {
    public init() {}

    public func launch(_ command: ProcessCommand, standardOutput: RedactedLogWriter, standardError: RedactedLogWriter)
        throws -> any RunningProcess
    {
        let process = Process()
        process.executableURL = command.executable
        process.arguments = command.arguments
        process.environment = ProcessEnvironment.environment(for: command)
        process.currentDirectoryURL = command.workingDirectory
        process.standardInput = FileHandle.nullDevice
        let output = Pipe()
        let error = Pipe()
        process.standardOutput = output
        process.standardError = error
        let (exits, exitContinuation) = AsyncStream.makeStream(of: ProcessExit.self)
        process.terminationHandler = { finished in
            let code = finished.terminationStatus
            exitContinuation.yield(
                finished.terminationReason == .uncaughtSignal ? .killed(signal: code) : .exited(code: code))
            exitContinuation.finish()
        }
        let pumps = [
            Self.pump(output.fileHandleForReading, into: standardOutput),
            Self.pump(error.fileHandleForReading, into: standardError),
        ]
        do {
            try process.run()
        } catch {
            for pump in pumps {
                pump.cancel()
            }
            throw LaunchError.cannotStart(path: command.executable.path, reason: "\(error)")
        }
        return FoundationRunningProcess(process: process, exits: exits, pumps: pumps)
    }

    private static let bufferedChunkLimit = 256

    private static func pump(_ handle: FileHandle, into writer: RedactedLogWriter) -> OutputPump {
        let (chunks, continuation) = AsyncStream.makeStream(
            of: Data.self, bufferingPolicy: .bufferingOldest(bufferedChunkLimit))
        handle.readabilityHandler = { readable in
            let data = readable.availableData
            if data.isEmpty {
                readable.readabilityHandler = nil
                continuation.finish()
            } else {
                continuation.yield(data)
            }
        }
        let finished = OutputPump.Finished()
        let task = Task {
            for await chunk in chunks {
                try? await writer.append(chunk)
            }
            try? await writer.finish()
            withExtendedLifetime(handle) {
                finished.flag.withLock { $0 = true }
            }
        }
        return OutputPump(task: task, finished: finished) {
            handle.readabilityHandler = nil
            continuation.finish()
        }
    }
}

struct OutputPump: Sendable {
    final class Finished: Sendable {
        let flag = Mutex(false)
    }

    let task: Task<Void, Never>
    let finished: Finished
    let stop: @Sendable () -> Void

    var isFinished: Bool {
        finished.flag.withLock { $0 }
    }

    func cancel() {
        stop()
        task.cancel()
    }
}

struct FoundationRunningProcess: RunningProcess {
    static let outputGracePeriod = Duration.seconds(2)
    static let outputPollInterval = Duration.milliseconds(20)

    let process: Process
    let exits: AsyncStream<ProcessExit>
    let pumps: [OutputPump]

    func waitForExit() async -> ProcessExit {
        let exit = await exits.first { _ in true } ?? .exited(code: process.terminationStatus)
        let deadline = ContinuousClock.now + Self.outputGracePeriod
        while ContinuousClock.now < deadline, !pumps.allSatisfy(\.isFinished) {
            try? await Task.sleep(for: Self.outputPollInterval)
        }
        return exit
    }

    func terminate() {
        process.terminate()
    }
}
