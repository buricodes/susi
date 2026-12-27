import CoreModels

public enum SteamClient {
    public static let gameID = GameID("steam")
    public static let displayName = "Steam"
    public static let installerAddress = "https://cdn.fastly.steamstatic.com/client/installer/SteamSetup.exe"
    public static let installerHosts: Set<String> = ["cdn.fastly.steamstatic.com"]
    public static let silentInstall = ["/S"]
    public static let clientFolderRelativePath = "drive_c/Program Files (x86)/Steam"
    public static let clientRelativePath = "\(clientFolderRelativePath)/steam.exe"
    public static let graphicsBackend = GraphicsBackend.dxmt
    public static let programBackends: [String: GraphicsBackend] = [
        "steam.exe": .wined3d, "steamwebhelper.exe": .wined3d,
    ]
    public static let shutdownArguments = ["-shutdown"]
    static let webHelperProgram = #"\steamwebhelper.exe"#
    static let toolAppIDs: Set<Int> = [228_980]

    public static let showWindowArguments = ["steam://open/main"]
    public static let showDownloadsArguments = ["steam://open/downloads"]

    public static func launchArguments(for appID: Int) -> [String] {
        ["-applaunch", String(appID)]
    }

    public static func installArguments(for appID: Int) -> [String] {
        ["steam://install/\(appID)"]
    }

    public static func storeArguments(for appID: Int) -> [String] {
        ["steam://store/\(appID)"]
    }
}
