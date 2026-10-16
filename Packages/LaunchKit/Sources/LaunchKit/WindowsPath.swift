import CoreModels
import Foundation

public enum WindowsPath {
    static let systemDrive = "C:"
    static let systemDriveFolder = "drive_c"
    static let rootDrive = "Z:"

    public static func url(for windowsPath: String, in wineprefix: URL) -> URL? {
        let parts = windowsPath.split(separator: "\\", omittingEmptySubsequences: true).map(String.init)
        guard let drive = parts.first, drive.caseInsensitiveCompare(systemDrive) == .orderedSame else {
            return nil
        }
        var url = wineprefix.appending(path: systemDriveFolder, directoryHint: .isDirectory)
        for part in parts.dropFirst() {
            guard let component = SafePathComponent(part) else {
                return nil
            }
            url.append(path: component.value, directoryHint: .isDirectory)
        }
        return url
    }

    public static func string(for url: URL, in wineprefix: URL) -> String? {
        let drive = wineprefix.appending(path: systemDriveFolder).standardizedFileURL.pathComponents
        let target = url.standardizedFileURL.pathComponents
        guard target.starts(with: drive) else {
            return nil
        }
        return ([systemDrive] + target.dropFirst(drive.count)).joined(separator: "\\")
    }

    public static func programPrefixes(in folder: URL, wineprefix: URL) -> [String] {
        let components = folder.standardizedFileURL.pathComponents.dropFirst()
        let root = ([rootDrive] + components).joined(separator: "\\") + "\\"
        let windows = string(for: folder, in: wineprefix).map { [$0 + "\\"] } ?? []
        return windows + [root, "/" + components.joined(separator: "/") + "/"]
    }
}
