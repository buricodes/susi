import CoreModels
import DiagnosticsKit
import Foundation
import LaunchKit
import RuntimeKit
import Testing

struct RealSteamTests {
    private static let environment = ProcessInfo.processInfo.environment
    private static let installation = environment["RUNTIMEKIT_WINE"]
    private static let wineprefix = environment["LAUNCHKIT_STEAM_PREFIX"]
    private static let appID = environment["LAUNCHKIT_STEAM_APP_ID"].flatMap(Int.init)

    @Test(
        .enabled(
            if: installation != nil && wineprefix != nil && appID != nil,
            "Set RUNTIMEKIT_WINE, LAUNCHKIT_STEAM_PREFIX (a signed in Steam's prefix) and LAUNCHKIT_STEAM_APP_ID"))
    func launchesAndStopsAnInstalledGameThroughSteam() async throws {
        let runtime = WineRuntime(installation: URL(filePath: try #require(Self.installation)))
        let wineprefix = URL(filePath: try #require(Self.wineprefix))
        let appID = try #require(Self.appID)
        let game = try #require(SteamLibrary.installedGames(in: wineprefix).first { $0.appID == appID })
        let steam = SteamController(runtime: runtime, wineprefix: wineprefix)
        try #require(try await !steam.isClientRunning())

        let client = try Self.startClient(runtime: runtime, wineprefix: wineprefix)
        do {
            try await Self.launchAndStop(game, through: steam)
        } catch {
            Issue.record(error)
        }
        try await steam.requestShutdown()
        if try await !steam.waitUntilClientClosed(limit: SteamController.shutdownLimit) {
            Issue.record("Steam did not shut down")
            try await steam.terminateEverything()
        }
        client.waitUntilExit()
    }

    private static func launchAndStop(_ game: SteamGame, through steam: SteamController) async throws {
        try await steam.requestLaunch(appID: game.appID, arguments: [])
        #expect(try await steam.waitUntilRunning(installFolder: game.installFolder))
        try await steam.stop(installFolder: game.installFolder)
        try await steam.waitUntilClosed(installFolder: game.installFolder)
        #expect(try await steam.isClientRunning())
    }

    private static func startClient(runtime: WineRuntime, wineprefix: URL) throws -> Process {
        let program = WindowsProgram(executable: wineprefix.appending(path: SteamClient.clientRelativePath))
        let command = runtime.makeCommand(running: program, prefix: wineprefix)
        let process = Process()
        process.executableURL = command.executable
        process.arguments = command.arguments
        process.environment = ProcessInfo.processInfo.environment.merging(command.environment) { _, new in new }
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        return process
    }
}
