import Foundation
import RuntimeKit

struct FakeInnoExtract: ProcessRunner {
    static let tool = URL(filePath: "/Fake/innoextract")

    let unpacks: [String]
    var recognises = true
    var extractExitCode: Int32 = 0

    func run(_ command: ProcessCommand, timeout: Duration) async throws -> ProcessResult {
        if command.arguments.first == "--info" {
            return ProcessResult(exitCode: recognises ? 0 : 1)
        }
        guard extractExitCode == 0, let index = command.arguments.firstIndex(of: "--output-dir") else {
            return ProcessResult(exitCode: extractExitCode, standardError: "bad installer")
        }
        let application = URL(filePath: command.arguments[index + 1]).appending(path: "app")
        for file in unpacks {
            let url = application.appending(path: file)
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: url)
        }
        return ProcessResult(exitCode: 0)
    }
}
