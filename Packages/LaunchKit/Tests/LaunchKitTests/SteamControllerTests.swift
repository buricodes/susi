import Foundation
import LaunchKit
import RuntimeKit
import Testing

struct WindowsPathTests {
    private let wineprefix = URL(filePath: "/Prefixes/steam/wine")

    @Test func turnsDriveCPathsIntoFolders() {
        let url = WindowsPath.url(for: #"c:\Program Files (x86)\Steam"#, in: wineprefix)
        #expect(url?.path == "/Prefixes/steam/wine/drive_c/Program Files (x86)/Steam")
    }

    @Test(arguments: [#"D:\Games"#, #"C:\..\Escape"#, #"C:\Games\..\..\Escape"#, "relative", ""])
    func refusesPathsOutsideDriveC(_ path: String) {
        #expect(WindowsPath.url(for: path, in: wineprefix) == nil)
    }

    @Test func turnsFoldersInDriveCIntoWindowsPaths() {
        let folder = wineprefix.appending(path: "drive_c/Program Files (x86)/Steam/steamapps/common/Game")
        #expect(
            WindowsPath.string(for: folder, in: wineprefix) == #"C:\Program Files (x86)\Steam\steamapps\common\Game"#)
        #expect(WindowsPath.string(for: URL(filePath: "/Elsewhere/Game"), in: wineprefix) == nil)
    }
}

struct WindowsProcessListTests {
    @Test func findsProcessesStartedFromAFolderIgnoringCase() async throws {
        let runner = FakeProcessRunner(
            processList: """
                  412 0:01.00 C:\\Program Files (x86)\\Steam\\steamapps\\common\\Game\\Game.exe -windowed
                  413 0:01.00 C:\\Program Files (x86)\\Steam\\steamapps\\common\\Game 2\\Game.exe
                 9001 0:01.00 /usr/bin/other
                """)
        let found = try await WindowsProcessList(runner: runner)
            .processIDs(runningFrom: [#"c:\program files (x86)\steam\steamapps\common\game\"#])
        #expect(found == [412])
        #expect(runner.commands.first?.arguments == ["-x", "-ww", "-o", "pid=,time=,command="])
    }
}

struct WindowsProcessMatchingTests {
    @Test func countsOnlyProgramsStartedFromThePathNotCommandsMentioningIt() async throws {
        let runner = FakeProcessRunner(
            processList: """
                  10 0:01.00 "C:\\Program Files (x86)\\Steam\\steamapps\\common\\Game\\Game.exe"
                  11 0:01.00 /bin/zsh -c tail -f C:\\Program Files (x86)\\Steam\\steamapps\\common\\Game\\log.txt
                  12 0:01.00 /usr/bin/grep Game
                """)
        let found = try await WindowsProcessList(runner: runner)
            .processIDs(runningFrom: [#"C:\Program Files (x86)\Steam\steamapps\common\Game\"#])
        #expect(found == [10])
    }
}

struct SteamControllerTests {
    private static let clientLine = "  100 0:01.00 C:\\Program Files (x86)\\Steam\\steam.exe\n"
    private static let webHelperLine =
        "  101 0:01.00 C:\\Program Files (x86)\\Steam\\bin\\cef\\cef.win64\\steamwebhelper.exe\n"
    private static let gameLine = "  200 0:01.00 C:\\Program Files (x86)\\Steam\\steamapps\\common\\Game\\Game.exe\n"

    private let fixture: SteamPrefixFixture
    private let runtime = FakeRuntime()

    init() throws {
        fixture = try SteamPrefixFixture()
    }

    private func controller(_ runner: FakeProcessRunner) -> SteamController {
        SteamController(
            runtime: runtime, wineprefix: fixture.wineprefix, runner: runner, pollInterval: .milliseconds(5))
    }

    private func writeConsoleLog(_ lines: String...) throws {
        let logs = fixture.client.appending(path: "logs")
        try FileManager.default.createDirectory(at: logs, withIntermediateDirectories: true)
        try Data(lines.joined(separator: "\n").utf8).write(to: logs.appending(path: "console_log.txt"))
    }

    @Test func waitsForSteamsWindowBeforeAskingToInstall() async throws {
        let runner = FakeProcessRunner(processList: Self.clientLine + Self.webHelperLine)
        let ready = "[2026-12-25 02:11:22] STARTUP main window never reported drawn"
        try writeConsoleLog("[2026-12-24 10:00:00] Console Log Start", ready, "[2026-12-25 02:11:12] Console Log Start")
        let request = Task { [controller = controller(runner)] in
            try await controller.requestOpenInWindow(SteamClient.installArguments(for: 70), windowLimit: .seconds(30))
        }
        try await Task.sleep(for: .milliseconds(100))
        #expect(runner.requests.isEmpty)
        try writeConsoleLog("[2026-12-25 02:11:12] Console Log Start", ready)
        try await request.value
        #expect(runner.requests.first?.arguments.contains("steam://install/70") == true)
    }

    @Test func asksAnywayWhenSteamNeverReportsItsWindow() async throws {
        let runner = FakeProcessRunner(processList: Self.clientLine + Self.webHelperLine)
        try await controller(runner).requestOpenInWindow(
            SteamClient.showWindowArguments, windowLimit: .milliseconds(20))
        #expect(runner.requests.count == 1)
    }

    @Test func asksTheRunningClientToLaunchAGame() async throws {
        let runner = FakeProcessRunner(processList: Self.clientLine + Self.webHelperLine)
        try await controller(runner).requestLaunch(appID: 2_709_570, arguments: ["-windowed"])
        let request = try #require(runner.requests.first)
        #expect(request.arguments.first?.hasSuffix("drive_c/Program Files (x86)/Steam/steam.exe") == true)
        #expect(Array(request.arguments.dropFirst()) == ["-applaunch", "2709570", "-windowed"])
        #expect(request.environment["WINEPREFIX"] == fixture.wineprefix.path)
    }

    @Test func asksTheRunningClientToOpenAStoreAddress() async throws {
        let runner = FakeProcessRunner(processList: Self.clientLine + Self.webHelperLine)
        try await controller(runner).requestOpen(SteamClient.installArguments(for: 1_174_180))
        let request = try #require(runner.requests.first)
        #expect(Array(request.arguments.dropFirst()) == ["steam://install/1174180"])
    }

    @Test func refusesToLaunchWhenTheClientIsNotRunning() async {
        let runner = FakeProcessRunner()
        await #expect(throws: SteamError.clientNotRunning) {
            try await controller(runner).requestLaunch(appID: 10, arguments: [])
        }
        #expect(runner.requests.isEmpty)
    }

    @Test func waitsUntilTheClientIsReadyBeforeAskingIt() async throws {
        let runner = FakeProcessRunner(processList: Self.clientLine)
        let steam = controller(runner)
        let request = Task { try await steam.requestLaunch(appID: 10, arguments: []) }
        try await Task.sleep(for: .milliseconds(50))
        #expect(runner.requests.isEmpty)
        runner.show(Self.clientLine + Self.webHelperLine)
        try await request.value
        #expect(runner.requests.count == 1)
    }

    @Test func reportsARefusedRequest() async {
        let runner = FakeProcessRunner(processList: Self.clientLine + Self.webHelperLine, exitCode: 1)
        await #expect(throws: SteamError.requestRefused(exitCode: 1)) {
            try await controller(runner).requestLaunch(appID: 10, arguments: [])
        }
    }

    @Test func recognisesTheClientStartedByItsMacPath() async throws {
        let client = fixture.client.appending(path: "steam.exe").path
        #expect(try await controller(FakeProcessRunner(processList: "  7 0:01.00 \(client)\n")).isClientRunning())
        #expect(try await !controller(FakeProcessRunner(processList: Self.gameLine)).isClientRunning())
    }

    @Test func shutsDownOnlyARunningClient() async throws {
        let idle = FakeProcessRunner()
        try await controller(idle).requestShutdown()
        #expect(idle.requests.isEmpty)
        let running = FakeProcessRunner(processList: Self.clientLine)
        try await controller(running).requestShutdown()
        #expect(running.requests.first?.arguments.last == "-shutdown")
    }

    @Test func waitsForAGameToStartAndClose() async throws {
        let runner = FakeProcessRunner()
        let steam = controller(runner)
        let folder = fixture.gameFolder("Game")
        #expect(try await !steam.waitUntilRunning(installFolder: folder, limit: .milliseconds(30)))
        runner.show(Self.gameLine)
        #expect(try await steam.waitUntilRunning(installFolder: folder, limit: .seconds(5)))
        runner.show("")
        try await steam.waitUntilClosed(installFolder: folder)
    }

    @Test func stopsOnlyTheGamesProcesses() async throws {
        let process = try Self.startSleeping(trappingTerminate: false)
        let runner = FakeProcessRunner(processList: Self.gameLine(for: process) + Self.clientLine)
        try await controller(runner).stop(installFolder: fixture.gameFolder("Game"), limit: .milliseconds(1))
        process.waitUntilExit()
        #expect(process.terminationReason == .uncaughtSignal)
        #expect(process.terminationStatus == SIGTERM)
    }

    @Test func endsAGameThatIgnoresTheRequestToStop() async throws {
        let process = try Self.startSleeping(trappingTerminate: true)
        try await Task.sleep(for: .milliseconds(200))
        let runner = FakeProcessRunner(processList: Self.gameLine(for: process))
        try await controller(runner).stop(installFolder: fixture.gameFolder("Game"), limit: .milliseconds(50))
        process.waitUntilExit()
        #expect(process.terminationStatus == SIGKILL)
    }

    @Test func forceStopEndsOnlyProgramsFromTheSteamFolder() async throws {
        let steamProgram = try Self.startSleeping(trappingTerminate: true)
        let other = try Self.startSleeping(trappingTerminate: false)
        defer { other.terminate() }
        let runner = FakeProcessRunner(
            processList: "  \(steamProgram.processIdentifier) 0:01.00 C:\\Program Files (x86)\\Steam\\steam.exe\n"
                + "  \(other.processIdentifier) 0:01.00 C:\\Games\\Other\\Other.exe\n")
        try await controller(runner).forceStopClient()
        steamProgram.waitUntilExit()
        #expect(steamProgram.terminationStatus == SIGKILL)
        #expect(other.isRunning)
    }

    private static func gameLine(for process: Process) -> String {
        "  \(process.processIdentifier) 0:01.00 C:\\Program Files (x86)\\Steam\\steamapps\\common\\Game\\x.exe\n"
    }

    private static func startSleeping(trappingTerminate: Bool) throws -> Process {
        let process = Process()
        process.executableURL = URL(filePath: trappingTerminate ? "/usr/bin/perl" : "/bin/sleep")
        process.arguments = trappingTerminate ? ["-e", "$SIG{TERM} = 'IGNORE'; sleep 30"] : ["30"]
        try process.run()
        return process
    }
}
