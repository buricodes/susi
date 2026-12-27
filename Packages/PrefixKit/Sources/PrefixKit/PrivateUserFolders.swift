import Foundation

public enum PrivateUserFolders {
    static let names = ["Desktop", "Documents", "Downloads", "Music", "Pictures", "Videos"]
    static let usersFolder = "drive_c/users"
    static let sharedUser = "Public"
    static let marker = ".susi-private"

    public static func apply(in wineprefix: URL) throws {
        for account in accounts(in: wineprefix) {
            for name in names {
                try makePrivate(account.appending(path: name, directoryHint: .isDirectory))
            }
        }
    }

    static func accounts(in wineprefix: URL) -> [URL] {
        let users = wineprefix.appending(path: usersFolder, directoryHint: .isDirectory)
        let names = (try? FileManager.default.contentsOfDirectory(atPath: users.path)) ?? []
        return names.filter { $0 != sharedUser && !$0.hasPrefix(".") }.sorted().map {
            users.appending(path: $0, directoryHint: .isDirectory)
        }
    }

    static func isPrivate(_ folder: URL) -> Bool {
        (try? FileManager.default.destinationOfSymbolicLink(atPath: folder.path)) == nil
            && FileManager.default.fileExists(atPath: folder.appending(path: marker).path)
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
