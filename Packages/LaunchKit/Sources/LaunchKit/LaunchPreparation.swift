import Foundation
import ProfileKit
import RuntimeKit

enum LaunchPreparation {
    static let metalOverlay = ["MTL_HUD_ENABLED": "1"]
    private static let overrideCodes: [ProfileDocument.DLLOverride: String] = [
        .native: "n", .builtin: "b", .nativeThenBuiltin: "n,b", .builtinThenNative: "b,n", .disabled: "",
    ]

    static func program(for request: LaunchRequest) throws -> WindowsProgram {
        let executable = try request.profile.executableURL(inGameFolder: request.gameFolder)
        guard FileManager.default.fileExists(atPath: executable.path) else {
            throw LaunchError.executableMissing(path: executable.path)
        }
        let launch = request.profile.document.launch
        var environment = launch?.environment ?? [:]
        if let overrides = launch?.dllOverrides, !overrides.isEmpty {
            environment["WINEDLLOVERRIDES"] = winedllOverrides(overrides)
        }
        if request.showsPerformanceOverlay {
            environment.merge(metalOverlay) { _, overlay in overlay }
        }
        let workingDirectory = try request.profile.workingDirectoryURL(inGameFolder: request.gameFolder)
        return WindowsProgram(
            executable: executable, arguments: launch?.arguments ?? [], environment: environment,
            workingDirectory: workingDirectory ?? executable.deletingLastPathComponent(),
            programArguments: launch?.programArguments ?? [:], opensFromDesktop: request.opensFromDesktop)
    }

    static func winedllOverrides(_ overrides: [String: ProfileDocument.DLLOverride]) -> String {
        overrides.keys.sorted().map { "\($0)=\(overrideCodes[overrides[$0] ?? .builtin] ?? "b")" }.joined(
            separator: ";")
    }
}
