import Foundation
import RuntimeKit
import Testing

struct RealProgramArgumentsTests {
    private static let installation = ProcessInfo.processInfo.environment["LAUNCHKIT_PROGRAM_ARGUMENTS_WINE"]

    @Test(.enabled(if: installation != nil, "Set LAUNCHKIT_PROGRAM_ARGUMENTS_WINE to a runtime with Wine patch 0005"))
    func addsArgumentsToProgramsStartedByOtherPrograms() async throws {
        let prefix = FileManager.default.temporaryDirectory.appending(path: "LaunchKitTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: prefix) }
        try FileManager.default.createDirectory(at: prefix, withIntermediateDirectories: true)
        let runtime = WineRuntime(installation: URL(filePath: try #require(Self.installation)))
        try await runtime.initialisePrefix(at: prefix)
        let shell = prefix.appending(path: "drive_c/windows/system32/cmd.exe")

        func output(echoing text: String, rules: [String: [String]]) async throws -> String {
            let program = WindowsProgram(
                executable: shell, arguments: ["/c", "cmd.exe", "/c", "echo", text], programArguments: rules)
            let command = runtime.makeCommand(running: program, prefix: prefix)
            let result = try await FoundationProcessRunner().run(command, timeout: .seconds(60))
            return result.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        #expect(try await output(echoing: "one", rules: ["CMD.exe": ["-added", "-again"]]) == "one -added -again")
        #expect(try await output(echoing: "-added", rules: ["cmd.exe": ["-added"]]) == "-added")
        #expect(try await output(echoing: "one", rules: ["other.exe": ["-added"], "md.exe": ["-added"]]) == "one")
        #expect(try await output(echoing: "one", rules: [:]) == "one")
        try await runtime.terminateProcesses(in: prefix)
    }
}
