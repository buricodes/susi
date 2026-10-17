import Foundation

public enum PrivateUserFolders {
    static let names = ["Desktop", "Documents", "Downloads", "Music", "Pictures", "Videos"]
    static let usersFolder = "drive_c/users"
    static let sharedUser = "Public"
    static let marker = ".susi-private"

    public static func apply(in wineprefix: URL) throws {
        let users = wineprefix.appending(path: usersFolder, directoryHint: .isDirectory)
        let accounts = (try? FileManager.default.contentsOfDirectory(atPath: users.path)) ?? []
        for account in accounts where account != sharedUser && !account.hasPrefix(".") {
            for name in names {
                try makePrivate(users.appending(path: account).appending(path: name, directoryHint: .isDirectory))
            }
        }
    }

    private static func makePrivate(_ folder: URL) throws {
        do {
            if (try? FileManager.default.destinationOfSymbolicLink(atPath: folder.path)) != nil {
                try FileManager.default.removeItem(at: folder)
            }
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let markerFile = folder.appending(path: marker)
            if !FileManager.default.fileExists(atPath: markerFile.path) {
                try Data().write(to: markerFile)
            }
        } catch {
            throw PrefixError.cannotCreate(path: folder.path, reason: "\(error)")
        }
    }
}
