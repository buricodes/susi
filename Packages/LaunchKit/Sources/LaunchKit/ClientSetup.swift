import CoreModels

public struct ClientSetup: Sendable, Equatable {
    public let gameID: GameID
    public let displayName: String
    public let installerAddress: String
    public let installerHosts: Set<String>
    public let silentInstall: [String]
    public let clientRelativePath: String
    public let graphicsBackend: GraphicsBackend
    public let programBackends: [String: GraphicsBackend]
    public let prefersCrossOverRuntime: Bool
    public var components: [WindowsComponentID] = []

    public static func isClient(_ game: GameID) -> Bool {
        [SteamClient.gameID, RockstarLauncher.gameID, EpicGamesLauncher.gameID].contains(game)
    }
}

extension SteamClient {
    public static let setup = ClientSetup(
        gameID: gameID, displayName: displayName, installerAddress: installerAddress, installerHosts: installerHosts,
        silentInstall: silentInstall, clientRelativePath: clientRelativePath, graphicsBackend: graphicsBackend,
        programBackends: programBackends, prefersCrossOverRuntime: false)
}

public enum RockstarLauncher {
    public static let gameID = GameID("rockstar-games-launcher")
    public static let setup = ClientSetup(
        gameID: gameID, displayName: "Rockstar Games Launcher",
        installerAddress: "https://gamedownloads.rockstargames.com/public/installer/Rockstar-Games-Launcher.exe",
        installerHosts: ["gamedownloads.rockstargames.com"], silentInstall: ["/quiet", "/norestart"],
        clientRelativePath: "drive_c/Program Files/Rockstar Games/Launcher/Launcher.exe", graphicsBackend: .wined3d,
        programBackends: [:], prefersCrossOverRuntime: true)
}

public enum EpicGamesLauncher {
    public static let gameID = GameID("epic-games-launcher")
    public static let setup = ClientSetup(
        gameID: gameID, displayName: "Epic Games Launcher",
        installerAddress:
            "https://launcher-public-service-prod06.ol.epicgames.com/launcher/api/installer/download/"
            + "EpicGamesLauncherInstaller.msi",
        installerHosts: ["launcher-public-service-prod06.ol.epicgames.com"], silentInstall: ["/qn"],
        clientRelativePath: "drive_c/Program Files/Epic Games/Launcher/Portal/Binaries/Win64/EpicGamesLauncher.exe",
        graphicsBackend: .dxmt,
        programBackends: ["EpicGamesLauncher.exe": .wined3d, "EpicWebHelper.exe": .wined3d],
        prefersCrossOverRuntime: true, components: [.wineMono])
}
