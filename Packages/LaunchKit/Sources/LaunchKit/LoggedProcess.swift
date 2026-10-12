import CoreModels
import DiagnosticsKit
import Foundation
import RuntimeKit

struct LoggedProcess: Sendable {
    let logs: LaunchLogDirectory
    let process: any RunningProcess
    let writers: [RedactedLogWriter]

    func waitForExit() async -> ProcessExit {
        let exit = await process.waitForExit()
        for writer in writers {
            try? await writer.finish()
        }
        return exit
    }
}

struct ProcessStarter: Sendable {
    let logsRoot: URL
    let redactor: any Redacting
    let launcher: any ProcessLauncher

    func start(_ command: ProcessCommand, for game: GameID, at date: Date) throws -> LoggedProcess {
        let logs = try LaunchLogDirectory.create(in: logsRoot, for: game, at: date)
        let output = try RedactedLogWriter(creating: logs.standardOutput, redactor: redactor)
        let errors = try RedactedLogWriter(creating: logs.standardError, redactor: redactor)
        let process = try launcher.launch(command, standardOutput: output, standardError: errors)
        return LoggedProcess(logs: logs, process: process, writers: [output, errors])
    }
}
