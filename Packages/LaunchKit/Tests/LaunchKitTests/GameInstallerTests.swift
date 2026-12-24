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

    private func gameInstaller(
        _ launcher: FakeLauncher, runtime: FakeRuntime = FakeRuntime(), unpacker: InnoSetupUnpacker? = nil
    ) -> GameInstaller {
        GameInstaller(
            runtime: runtime, prefixes: fixture.prefixes, logsRoot: fixture.logsRoot, redactor: SecretRedactor(),
            launcher: launcher, unpacker: unpacker)
    }

    @Test func runsTheInstallerInANewPrefixAndFindsTheGame() async throws {
        let launcher = FakeLauncher(
            .exits(.exited(code: 0)),
            onLaunch: Self.installs(["Program Files/Example/Example.exe", "Program Files/Example/unins000.exe"]))
        let installation = try await gameInstaller(launcher).install(installer, for: game)
        #expect(installation.candidates.map(\.lastPathComponent) == ["Example.exe"])
        #expect(installation.candidates.first?.path.hasPrefix(installation.prefix.wineprefix.path) == true)
        #expect(launcher.commands.first?.arguments.first == installer.path)
        let logs = try #require(installation.logs)
        #expect(FileManager.default.fileExists(atPath: logs.appending(path: "stdout.log").path))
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

    @Test func unpacksInnoSetupInstallersInsteadOfRunningThem() async throws {
        let runner = FakeInnoExtract(unpacks: ["Superposition.exe", "bin/launcher.exe", "unins000.exe"])
        let launcher = FakeLauncher(.exits(.exited(code: 0)))
        let installation = try await gameInstaller(
            launcher, unpacker: InnoSetupUnpacker(tool: FakeInnoExtract.tool, runner: runner)
        )
        .install(installer, for: game)
        #expect(launcher.commands.isEmpty)
        #expect(installation.candidates.map(\.lastPathComponent) == ["Superposition.exe", "launcher.exe"])
        #expect(
            installation.candidates.first?.path.hasSuffix("drive_c/Program Files/installed-game/Superposition.exe")
                == true)
    }

    @Test func runsInstallersThatAreNotInnoSetup() async throws {
        let runner = FakeInnoExtract(unpacks: [], recognises: false)
        let launcher = FakeLauncher(
            .exits(.exited(code: 0)), onLaunch: Self.installs(["Program Files/Example/Example.exe"]))
        let installation = try await gameInstaller(
            launcher, unpacker: InnoSetupUnpacker(tool: FakeInnoExtract.tool, runner: runner)
        )
        .install(installer, for: game)
        #expect(launcher.commands.count == 1)
        #expect(installation.candidates.map(\.lastPathComponent) == ["Example.exe"])
    }

    @Test func removesEverythingWhenUnpackingFails() async throws {
        let runner = FakeInnoExtract(unpacks: [], extractExitCode: 1)
        await #expect(throws: InstallError.self) {
            try await gameInstaller(
                FakeLauncher(.exits(.exited(code: 0))),
                unpacker: InnoSetupUnpacker(tool: FakeInnoExtract.tool, runner: runner)
            )
            .install(installer, for: game)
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

    @Test func passesOptionsToTheInstaller() async throws {
        let launcher = FakeLauncher(.exits(.exited(code: 0)), onLaunch: Self.installs(["Program Files/Game/Game.exe"]))
        _ = try await gameInstaller(launcher).install(installer, for: game, arguments: ["/S"])
        #expect(launcher.commands.first?.arguments == [installer.path, "/S"])
    }

    private func package() throws -> URL {
        let package = installer.deletingLastPathComponent().appending(path: "My App.MSI")
        try Data().write(to: package)
        return package
    }

    @Test func opensInstallerPackagesWithWindowsInstaller() async throws {
        let launcher = FakeLauncher(.exits(.exited(code: 0)), onLaunch: Self.installs(["Program Files/App/App.exe"]))
        let package = try package()
        let installation = try await gameInstaller(launcher).install(package, for: game)
        let arguments = try #require(launcher.commands.first?.arguments)
        let windowsPath = "Z:" + package.standardizedFileURL.path.replacingOccurrences(of: "/", with: "\\")
        #expect(arguments.first?.hasSuffix("drive_c/windows/system32/msiexec.exe") == true)
        #expect(Array(arguments.dropFirst()) == ["/i", windowsPath])
        #expect(installation.candidates.map(\.lastPathComponent) == ["App.exe"])
    }

    @Test func acceptsThatAnInstallerPackageWantsARestart() async throws {
        let launcher = FakeLauncher(.exits(.exited(code: 194)), onLaunch: Self.installs(["Program Files/App/App.exe"]))
        let installation = try await gameInstaller(launcher).install(try package(), for: game)
        #expect(installation.candidates.count == 1)
    }

    @Test func treatsTheRestartCodeAsAFailureForOtherInstallers() async throws {
        await #expect(throws: InstallError.installerFailed(.exited(code: 194))) {
            try await gameInstaller(FakeLauncher(.exits(.exited(code: 194)))).install(installer, for: game)
        }
    }

    @Test func findsAppsInstalledForOneUserButNotTemporaryOrUpdaterPrograms() async throws {
        let local = "users/someone/AppData/Local"
        let launcher = FakeLauncher(
            .exits(.exited(code: 0)),
            onLaunch: Self.installs([
                "\(local)/chat/chat.exe", "\(local)/chat/Update.exe", "\(local)/chat/app-1.0/chat.exe",
                "\(local)/chat/app-1.0/squirrel.exe", "\(local)/Temp/unpacked/helper.exe",
            ]))
        let candidates = try await gameInstaller(launcher).install(installer, for: game).candidates
        #expect(candidates.map(\.lastPathComponent) == ["chat.exe", "chat.exe"])
        #expect(candidates.first?.path.hasSuffix("Local/chat/chat.exe") == true)
    }

    @Test func refusesAMissingInstaller() async throws {
        await #expect(throws: InstallError.installerMissing(path: "/nonexistent/setup.exe")) {
            try await gameInstaller(FakeLauncher(.exits(.exited(code: 0)))).install(
                URL(filePath: "/nonexistent/setup.exe"), for: game)
        }
        #expect(try await fixture.prefixes.prefix(for: game) == nil)
    }
}
