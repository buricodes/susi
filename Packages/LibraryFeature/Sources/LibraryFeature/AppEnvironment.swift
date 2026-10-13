import Foundation

public struct AppEnvironment: Sendable {
    public let supportFolder: URL
    public let homeFolder: URL
    public let userName: String
    public let catalogueFolder: URL?

    public init(supportFolder: URL, homeFolder: URL, userName: String, catalogueFolder: URL? = nil) {
        self.supportFolder = supportFolder
        self.homeFolder = homeFolder
        self.userName = userName
        self.catalogueFolder = catalogueFolder
    }

    public static func standard(bundleIdentifier: String) -> AppEnvironment {
        let applicationSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return AppEnvironment(
            supportFolder: applicationSupport.appending(path: bundleIdentifier, directoryHint: .isDirectory),
            homeFolder: FileManager.default.homeDirectoryForCurrentUser, userName: NSUserName(),
            catalogueFolder: Bundle.main.resourceURL?.appending(path: "Profiles", directoryHint: .isDirectory))
    }

    var stateFolder: URL {
        supportFolder.appending(path: "State", directoryHint: .isDirectory)
    }

    var prefixesFolder: URL {
        supportFolder.appending(path: "Prefixes", directoryHint: .isDirectory)
    }

    var logsFolder: URL {
        supportFolder.appending(path: "Logs", directoryHint: .isDirectory)
    }

    var runtimesFolder: URL {
        supportFolder.appending(path: "Runtimes", directoryHint: .isDirectory)
    }
}
