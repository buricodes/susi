import CoreModels
import Foundation
import LaunchKit
import PrefixKit
import RuntimeKit
import Testing

struct GameInstallerTests {
    private let fixture: LaunchFixture
    private let installer: URL
    private let game = GameID("installed-game")

    init() throws {
        fixture = try LaunchFixture()
        installer = fixture.root.appending(path: "Downloads/setup.exe")
        try FileManager.default.createDirectory(
            at: installer.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: installer)
    }

    private static func installs(_ files: [String]) -> @Sendable (ProcessCommand) -> Void {
        { command in
            guard let prefix = command.environment["WINEPREFIX"] else {
                return
            }
            for file in files {
                let url = URL(filePath: prefix).appending(path: "drive_c/\(file)")
                try? FileManager.default.createDirectory(
                    at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                try? Data().write(to: url)
            }
        }
    }

    private func gameInstaller(_ launcher: FakeLauncher, runtime: FakeRuntime = FakeRuntime()) -> GameInstaller {
        GameInstaller(
            runtime: runtime, prefixes: fixture.prefixes, logsRoot: fixture.logsRoot, redactor: SecretRedactor(),
            launcher: launcher)
    }

    @Test func runsTheInstallerInANewPrefixAndFindsTheGame() async throws {
        let launcher = FakeLauncher(
            .exits(.exited(code: 0)),
            onLaunch: Self.installs(["Program Files/Example/Example.exe", "Program Files/Example/unins000.exe"]))
        let installation = try await gameInstaller(launcher).install(installer, for: game)
        #expect(installation.candidates.map(\.lastPathComponent) == ["Example.exe"])
        #expect(installation.candidates.first?.path.hasPrefix(installation.prefix.wineprefix.path) == true)
        #expect(launcher.commands.first?.arguments.first == installer.path)
        #expect(FileManager.default.fileExists(atPath: installation.logs.appending(path: "stdout.log").path))
    }

    @Test func ignoresProgramsThatExistedBeforeTheInstaller() async throws {
        let launcher = FakeLauncher(
            .exits(.exited(code: 0)), onLaunch: Self.installs(["Program Files (x86)/Game/game.exe"]))
        let installation = try await gameInstaller(launcher).install(installer, for: game)
        #expect(installation.candidates.map(\.lastPathComponent) == ["game.exe"])
    }

    @Test func removesEverythingWhenTheInstallerFails() async throws {
        let launcher = FakeLauncher(
            .exits(.exited(code: 1)), onLaunch: Self.installs(["Program Files/Example/Example.exe"]))
        await #expect(throws: InstallError.installerFailed(.exited(code: 1))) {
            try await gameInstaller(launcher).install(installer, for: game)
        }
        #expect(try await fixture.prefixes.prefix(for: game) == nil)
    }

    @Test func removesEverythingWhenCancelled() async throws {
        let runtime = FakeRuntime()
        let installer = gameInstaller(FakeLauncher(.runsUntilTerminated), runtime: runtime)
        let setup = self.installer
        let game = self.game
        let installation = Task { try await installer.install(setup, for: game) }
        for _ in 0..<100 where runtime.terminatedPrefixes.isEmpty {
            if (try? await installer.cancel(game)) != nil {
                break
            }
            try await Task.sleep(for: .milliseconds(10))
        }
        await #expect(throws: InstallError.cancelled) {
            try await installation.value
        }
        #expect(try await fixture.prefixes.prefix(for: game) == nil)
    }

    @Test func cancelsBeforeTheInstallerStarts() async throws {
        let installer = gameInstaller(FakeLauncher(.exits(.exited(code: 0))))
        let setup = self.installer
        let game = self.game
        let installation = Task {
            try await installer.install(setup, for: game) { phase in
                if phase == .creatingEnvironment {
                    try? await installer.cancel(game)
                }
            }
        }
        await #expect(throws: InstallError.cancelled) {
            try await installation.value
        }
        #expect(try await fixture.prefixes.prefix(for: game) == nil)
    }

    @Test func neverRemovesAnExistingPrefix() async throws {
        _ = try await fixture.prefixes.createPrefix(for: game, runtime: FakeRuntime(), runtimeVersion: "11.0")
        await #expect(throws: PrefixError.alreadyExists(PrefixID("installed-game"))) {
            try await gameInstaller(FakeLauncher(.exits(.exited(code: 0)))).install(installer, for: game)
        }
        #expect(try await fixture.prefixes.prefix(for: game) != nil)
    }

    @Test func refusesAMissingInstaller() async throws {
        await #expect(throws: InstallError.installerMissing(path: "/nonexistent/setup.exe")) {
            try await gameInstaller(FakeLauncher(.exits(.exited(code: 0)))).install(
                URL(filePath: "/nonexistent/setup.exe"), for: game)
        }
        #expect(try await fixture.prefixes.prefix(for: game) == nil)
    }
}
