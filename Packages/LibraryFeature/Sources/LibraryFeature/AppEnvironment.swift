import Foundation

public struct AppEnvironment: Sendable {
    public let supportFolder: URL
    public let homeFolder: URL
    public let userName: String
    public let catalogueRoot: URL?

    public init(supportFolder: URL, homeFolder: URL, userName: String, catalogueRoot: URL? = nil) {
        self.supportFolder = supportFolder
        self.homeFolder = homeFolder
        self.userName = userName
        self.catalogueRoot = catalogueRoot
    }

    public static func standard(bundleIdentifier: String) -> AppEnvironment {
        let applicationSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return AppEnvironment(
            supportFolder: applicationSupport.appending(path: bundleIdentifier, directoryHint: .isDirectory),
            homeFolder: FileManager.default.homeDirectoryForCurrentUser, userName: NSUserName(),
            catalogueRoot: Bundle.main.resourceURL)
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

    var downloadsFolder: URL {
        supportFolder.appending(path: "Downloads", directoryHint: .isDirectory)
    }

    var d3dmetalFolder: URL {
        supportFolder.appending(path: "D3DMetal", directoryHint: .isDirectory)
    }

    var runtimesFolder: URL {
        supportFolder.appending(path: "Runtimes", directoryHint: .isDirectory)
    }
}
