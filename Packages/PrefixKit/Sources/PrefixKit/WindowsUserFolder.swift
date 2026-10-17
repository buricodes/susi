import Foundation

public enum WindowsUserFolder {
    public static func location(in wineprefix: URL) -> URL? {
        let users = wineprefix.appending(path: PrivateUserFolders.usersFolder, directoryHint: .isDirectory)
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: users.path) else {
            return nil
        }
        let accounts = names.filter { $0 != PrivateUserFolders.sharedUser && !$0.hasPrefix(".") }
        return accounts.count == 1 ? users.appending(path: accounts[0], directoryHint: .isDirectory) : users
    }
}
