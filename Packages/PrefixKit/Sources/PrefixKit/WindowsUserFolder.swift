import Foundation

public enum WindowsUserFolder {
    public static func location(in wineprefix: URL) -> URL? {
        let users = wineprefix.appending(path: PrivateUserFolders.usersFolder, directoryHint: .isDirectory)
        guard FileManager.default.fileExists(atPath: users.path) else {
            return nil
        }
        let accounts = PrivateUserFolders.accounts(in: wineprefix)
        return accounts.count == 1 ? accounts[0] : users
    }
}
