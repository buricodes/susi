import Foundation
import RuntimeKit
import Testing

struct WineRuntimeTests {
    private let fixture: WineInstallationFixture

    init() throws {
        fixture = try WineInstallationFixture()
    }

    @Test(arguments: [("wine-11.0", "11.0"), ("wine-9.0 (SikarugirCX 24.0.7)", "9.0"), ("wine-11.18-staging", "11.18")])
    func reportsTheVersionAndArchitecture(output: String, version: String) async {
        let runtime = WineRuntime(
            installation: fixture.installation, runner: FakeProcessRunner.healthyWine(version: output))
        #expect(await runtime.healthCheck() == .healthy(RuntimeInfo(version: version, architectures: [.intel])))
    }

    @Test func reportsMissingFiles() async throws {
        let incomplete = try WineInstallationFixture(binaries: ["wine"])
        let runtime = WineRuntime(installation: incomplete.installation, runner: FakeProcessRunner.healthyWine())
        let wineserver = incomplete.installation.appending(path: "bin/wineserver").path
        #expect(await runtime.healthCheck() == .unhealthy(.missingFiles(path: wineserver)))
    }

    @Test func reportsMissingRosetta() async {
        let runner = FakeProcessRunner { _ in ProcessResult(exitCode: 1) }
        let runtime = WineRuntime(installation: fixture.installation, runner: runner)
        #expect(await runtime.healthCheck() == .unhealthy(.rosettaMissing))
    }

    @Test func explainsWhenMacOSBlocksWine() async {
        let runner = FakeProcessRunner { command in
            command.arguments == ["--version"]
                ? ProcessResult(exitCode: 9, wasKilledBySignal: true) : ProcessResult(exitCode: 0)
        }
        let runtime = WineRuntime(installation: fixture.installation, runner: runner)
        let wine = fixture.installation.appending(path: "bin/wine").path
        let health = await runtime.healthCheck()
        #expect(health == .unhealthy(.blockedByMacOS(path: wine)))
        if case .unhealthy(let error) = health {
            #expect(error.suggestedActions.first?.title.contains("Privacy & Security") == true)
        }
    }

    @Test func reportsUnexpectedVersionOutput() async {
        let runtime = WineRuntime(
            installation: fixture.installation, runner: FakeProcessRunner.healthyWine(version: "hello"))
        let wine = fixture.installation.appending(path: "bin/wine").path
        #expect(await runtime.healthCheck() == .unhealthy(.unexpectedOutput(path: wine, output: "hello")))
    }

    @Test func buildsLaunchCommandsAsArgumentLists() {
        let runtime = WineRuntime(installation: fixture.installation, runner: FakeProcessRunner.healthyWine())
        let program = WindowsProgram(
            executable: URL(filePath: "/Games/Example/Game.exe"), arguments: ["-windowed", "; rm -rf ~"],
            environment: ["WINEESYNC": "1", "WINEPREFIX": "/elsewhere"],
            workingDirectory: URL(filePath: "/Games/Example"))
        let command = runtime.makeCommand(running: program, prefix: URL(filePath: "/Prefixes/example"))
        #expect(command.executable == fixture.installation.appending(path: "bin/wine"))
        #expect(command.arguments == ["/Games/Example/Game.exe", "-windowed", "; rm -rf ~"])
        #expect(
            command.environment == [
                "WINEESYNC": "1", "WINEPREFIX": "/Prefixes/example", "WINEDLLOVERRIDES": "mscoree,mshtml=",
            ])
        #expect(command.workingDirectory == URL(filePath: "/Games/Example"))
    }

    @Test func opensDesktopProgramsWithoutSusisLogPipes() {
        let runtime = WineRuntime(installation: fixture.installation, runner: FakeProcessRunner.healthyWine())
        let program = WindowsProgram(
            executable: URL(filePath: "/Apps/My Editor/Editor.exe"), arguments: ["a b"], opensFromDesktop: true)
        let command = runtime.makeCommand(running: program, prefix: URL(filePath: "/Prefixes/editor"))
        #expect(command.arguments == ["start", "/wait", "/unix", "/Apps/My Editor/Editor.exe", "a b"])
    }

    @Test func passesArgumentsForNamedProgramsToWine() {
        let runtime = WineRuntime(installation: fixture.installation, runner: FakeProcessRunner.healthyWine())
        let program = WindowsProgram(
            executable: URL(filePath: "/Games/Store/Store.exe"),
            programArguments: ["Second.exe": ["-d"], "First.exe": ["-a", "-b"]])
        let command = runtime.makeCommand(running: program, prefix: URL(filePath: "/Prefixes/store"))
        #expect(
            command.environment["WINE_PROGRAM_ARGUMENTS"] == "First.exe=-a\nFirst.exe=-b\nSecond.exe=-d")
        #expect(command.arguments == ["/Games/Store/Store.exe"])
    }

    @Test func pointsLaunchesAtTheRuntimesOwnVideoPlugins() throws {
        let runtime = WineRuntime(installation: fixture.installation, runner: FakeProcessRunner.healthyWine())
        let program = WindowsProgram(
            executable: URL(filePath: "/Games/Example/Game.exe"),
            environment: ["GST_PLUGIN_SYSTEM_PATH": "/elsewhere"])
        let prefix = URL(filePath: "/Prefixes/example")
        #expect(runtime.makeCommand(running: program, prefix: prefix).environment["GST_REGISTRY"] == nil)

        let plugins = fixture.installation.appending(path: "lib/gstreamer-1.0")
        try FileManager.default.createDirectory(at: plugins, withIntermediateDirectories: true)
        let environment = runtime.makeCommand(running: program, prefix: prefix).environment
        #expect(environment["GST_PLUGIN_SYSTEM_PATH"] == plugins.path)
        #expect(environment["GST_REGISTRY"] == "/Prefixes/example/gstreamer-registry.bin")
        #expect(environment["GST_REGISTRY_FORK"] == "no")
    }

    @Test func initialisesPrefixesWithWinebootThenWaitsForWineserver() async throws {
        let runner = FakeProcessRunner.healthyWine()
        let runtime = WineRuntime(installation: fixture.installation, runner: runner)
        try await runtime.initialisePrefix(at: URL(filePath: "/Prefixes/example"))
        #expect(runner.commands.map(\.arguments) == [["wineboot", "--init"], ["-w"]])
        #expect(runner.commands.allSatisfy { $0.environment["WINEPREFIX"] == "/Prefixes/example" })
        #expect(runner.commands.first?.environment["WINEDLLOVERRIDES"] == "mscoree,mshtml=")
    }

    @Test func keepsTheProgramsOwnDLLOverrides() {
        let runtime = WineRuntime(installation: fixture.installation, runner: FakeProcessRunner.healthyWine())
        let program = WindowsProgram(
            executable: URL(filePath: "/Games/Game.exe"), environment: ["WINEDLLOVERRIDES": "d3d11=b;dxgi=n,b"])
        let command = runtime.makeCommand(running: program, prefix: URL(filePath: "/Prefixes/example"))
        #expect(command.environment["WINEDLLOVERRIDES"] == "mscoree,mshtml=;d3d11=b;dxgi=n,b")
    }

    @Test func updatesPrefixesWithWinebootThenEndsProgramsTheUpdateStarted() async throws {
        let runner = FakeProcessRunner.healthyWine()
        let runtime = WineRuntime(installation: fixture.installation, runner: runner)
        try await runtime.updatePrefix(at: URL(filePath: "/Prefixes/example"))
        #expect(runner.commands.map(\.arguments) == [["wineboot", "--update"], ["-k"]])
        #expect(runner.commands.first?.environment["WINEDLLOVERRIDES"] == "mscoree,mshtml=")
    }

    @Test func stopsEveryWineProcessInAPrefix() async throws {
        let runner = FakeProcessRunner.healthyWine()
        let runtime = WineRuntime(installation: fixture.installation, runner: runner)
        try await runtime.terminateProcesses(in: URL(filePath: "/Prefixes/example"))
        #expect(runner.commands.map(\.arguments) == [["-k"]])
        #expect(runner.commands.first?.executable == fixture.installation.appending(path: "bin/wineserver"))
        #expect(runner.commands.first?.environment == ["WINEPREFIX": "/Prefixes/example"])
    }

    @Test func reportsFailedPrefixInitialisation() async {
        let runner = FakeProcessRunner { _ in ProcessResult(exitCode: 1, standardError: "boom") }
        let runtime = WineRuntime(installation: fixture.installation, runner: runner)
        await #expect(throws: RuntimeError.self) {
            try await runtime.initialisePrefix(at: URL(filePath: "/Prefixes/example"))
        }
    }
}
