import CoreModels
import DiagnosticsKit
import Foundation
import LaunchKit
import PrefixKit
import ProfileKit

final class LaunchFixture {
    static let profileJSON = """
        {
          "schemaVersion": 1, "profileId": "example-game", "profileVersion": 1, "displayName": "Example Game",
          "installation": {"method": "existingFolder", "executableRelativePath": "Example/Win64/Game.exe"},
          "runtime": {"runtimeId": "wine"},
          "graphics": {"backend": "dxmt", "programOverrides": {"launcher.exe": "wined3d"}},
          "launch": {"arguments": ["-windowed", "SECRET"], "environment": {"WINEESYNC": "1"},
                     "dllOverrides": {"dxgi": "native,builtin", "d3d11": "builtin"}},
          "compatibility": {"status": "untested"}
        }
        """

    let root: URL
    let gameFolder: URL
    let logsRoot: URL
    let prefixes: PrefixManager
    let game = GameID("example-game")

    init(createExecutable: Bool = true) throws {
        root = FileManager.default.temporaryDirectory.appending(path: "LaunchKitTests-\(UUID().uuidString)")
        gameFolder = root.appending(path: "Game")
        logsRoot = root.appending(path: "Logs")
        prefixes = PrefixManager(root: root.appending(path: "Prefixes"))
        let executableFolder = gameFolder.appending(path: "Example/Win64")
        try FileManager.default.createDirectory(at: executableFolder, withIntermediateDirectories: true)
        if createExecutable {
            try Data().write(to: executableFolder.appending(path: "Game.exe"))
        }
    }

    deinit {
        try? FileManager.default.removeItem(at: root)
    }

    func request(dependencies: [String] = []) throws -> LaunchRequest {
        var object = try JSONSerialization.jsonObject(with: Data(Self.profileJSON.utf8)) as? [String: Any] ?? [:]
        object["dependencies"] = dependencies
        let profile = try ProfileValidator(supportedRuntimes: [RuntimeID("wine")]).validate(
            JSONSerialization.data(withJSONObject: object))
        return LaunchRequest(gameID: game, profile: profile, gameFolder: gameFolder)
    }

    func supervisor(runtime: FakeRuntime = FakeRuntime(), launcher: any ProcessLauncher) -> LaunchSupervisor {
        LaunchSupervisor(
            runtime: runtime, prefixes: prefixes, components: FakeComponentSource(), logsRoot: logsRoot,
            redactor: SecretRedactor(), launcher: launcher, startupPeriod: .milliseconds(100))
    }
}
