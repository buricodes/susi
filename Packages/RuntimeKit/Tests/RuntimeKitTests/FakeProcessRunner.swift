import Foundation
import RuntimeKit
import Synchronization

final class FakeProcessRunner: ProcessRunner {
    private let respond: @Sendable (ProcessCommand) -> ProcessResult
    private let recorded = Mutex<[ProcessCommand]>([])

    init(respond: @escaping @Sendable (ProcessCommand) -> ProcessResult) {
        self.respond = respond
    }

    var commands: [ProcessCommand] {
        recorded.withLock { $0 }
    }

    func run(_ command: ProcessCommand, timeout: Duration) async throws -> ProcessResult {
        recorded.withLock { $0.append(command) }
        return respond(command)
    }

    static func healthyWine(version: String = "wine-11.0") -> FakeProcessRunner {
        FakeProcessRunner { command in
            command.arguments == ["--version"]
                ? ProcessResult(exitCode: 0, standardOutput: "\(version)\n") : ProcessResult(exitCode: 0)
        }
    }
}
