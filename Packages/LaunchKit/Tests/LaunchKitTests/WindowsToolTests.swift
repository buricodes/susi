import Foundation
import RuntimeKit
import Testing

@testable import LaunchKit

struct WindowsToolTests {
    private static let prefix = URL(filePath: "/Prefixes/game/wine")

    @Test func opensThroughStartSoTheToolOutlivesTheRequest() async throws {
        let runner = FakeProcessRunner()

        try await WindowsTool.controllers.open(with: FakeRuntime(), wineprefix: Self.prefix, runner: runner)

        let command = try #require(runner.commands.first)
        #expect(
            command.arguments == [
                "/Prefixes/game/wine/drive_c/windows/system32/start.exe", "control.exe", "joy.cpl",
            ])
        #expect(command.environment["WINEPREFIX"] == Self.prefix.path)
    }

    @Test func reportsAToolThatDidNotOpen() async {
        await #expect(throws: WindowsToolError.didNotOpen(.taskManager, exitCode: 1)) {
            try await WindowsTool.taskManager.open(
                with: FakeRuntime(), wineprefix: Self.prefix, runner: FakeProcessRunner(exitCode: 1))
        }
    }
}
