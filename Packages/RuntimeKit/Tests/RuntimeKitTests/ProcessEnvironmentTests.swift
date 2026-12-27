import Foundation
import RuntimeKit
import Testing

struct ProcessEnvironmentTests {
    private let command = ProcessCommand(
        executable: URL(filePath: "/Fake/wine"), arguments: [], environment: ["WINEPREFIX": "/Prefixes/game"])

    @Test func dropsHostSettingsThatChangeWindowsBehaviour() {
        let host = [
            "PATH": "/usr/bin", "NoDefaultCurrentDirectoryInExePath": "1", "WINEDEBUG": "+all", "WINEPREFIX": "/x",
        ]
        #expect(
            ProcessEnvironment.environment(for: command, inheriting: host) == [
                "PATH": "/usr/bin", "WINEPREFIX": "/Prefixes/game",
            ])
    }

    @Test func keepsTheCommandsOwnSettings() {
        #expect(ProcessEnvironment.environment(for: command, inheriting: [:]) == ["WINEPREFIX": "/Prefixes/game"])
    }
}
