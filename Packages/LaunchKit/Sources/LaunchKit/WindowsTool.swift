import CoreModels
import Foundation
import RuntimeKit

public enum WindowsTool: String, CaseIterable, Identifiable, Sendable {
    case taskManager
    case wineSettings
    case uninstaller
    case controllers

    static let startTimeout = Duration.seconds(60)
    private static let systemFolder = "drive_c/windows/system32"

    public var id: Self { self }

    public var title: String {
        switch self {
        case .taskManager: "Task Manager"
        case .wineSettings: "Wine Settings"
        case .uninstaller: "Uninstall Programs"
        case .controllers: "Game Controllers"
        }
    }

    public var explanation: String {
        switch self {
        case .taskManager: "See what is running in Windows and end a program that is stuck."
        case .wineSettings: "Screen, sound and Windows version settings of this environment."
        case .uninstaller: "Remove a Windows program from this environment."
        case .controllers: "Check that Windows sees your controller, and test its buttons."
        }
    }

    var command: [String] {
        switch self {
        case .taskManager: ["taskmgr.exe"]
        case .wineSettings: ["winecfg.exe"]
        case .uninstaller: ["uninstaller.exe"]
        case .controllers: ["control.exe", "joy.cpl"]
        }
    }

    public func open(
        with runtime: any CompatibilityRuntime, wineprefix: URL, runner: any ProcessRunner = FoundationProcessRunner()
    ) async throws {
        let folder = wineprefix.appending(path: Self.systemFolder)
        let program = WindowsProgram(
            executable: folder.appending(path: "start.exe"), arguments: command, workingDirectory: folder)
        let result = try await runner.run(
            runtime.makeCommand(running: program, prefix: wineprefix), timeout: Self.startTimeout)
        guard result.exitCode == 0 else {
            throw WindowsToolError.didNotOpen(self, exitCode: result.exitCode)
        }
    }
}

public enum WindowsToolError: UserFacingError, Equatable {
    case environmentNotReady
    case didNotOpen(WindowsTool, exitCode: Int32)

    public var category: FailureCategory {
        switch self {
        case .environmentNotReady: .configurationError
        case .didNotOpen: .unknown
        }
    }

    public var userMessage: String {
        switch self {
        case .environmentNotReady: "This Windows environment is not ready yet."
        case .didNotOpen(let tool, _): "\(tool.title) did not open."
        }
    }

    public var technicalDetail: String {
        switch self {
        case .environmentNotReady: "No prefix exists, or it was made or last updated by another runtime"
        case .didNotOpen(let tool, let exitCode):
            "start.exe \(tool.command.joined(separator: " ")) exited with \(exitCode)"
        }
    }

    public var suggestedActions: [SuggestedAction] {
        switch self {
        case .environmentNotReady: [SuggestedAction(title: "Start it once with Play or Open, then try again.")]
        case .didNotOpen: [SuggestedAction(title: "Try again. If it keeps failing, use Repair.")]
        }
    }
}
