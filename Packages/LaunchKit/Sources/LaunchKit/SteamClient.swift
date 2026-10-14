import CoreModels

public enum SteamClient {
    public static let gameID = GameID("steam")
    public static let displayName = "Steam"
    public static let installerAddress = "https://cdn.fastly.steamstatic.com/client/installer/SteamSetup.exe"
    public static let installerHosts: Set<String> = ["cdn.fastly.steamstatic.com"]
    public static let silentInstall = ["/S"]
    public static let clientRelativePath = "drive_c/Program Files (x86)/Steam/steam.exe"
    public static let graphicsBackend = GraphicsBackend.wined3d
}
