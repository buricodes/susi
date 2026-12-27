import Foundation
import RuntimeKit

public enum WindowsInstallerPackage {
    public static let fileExtension = "msi"
    static let installerProgram = "drive_c/windows/system32/msiexec.exe"
    static let restartNeededExitCode: Int32 = 3010 & 0xFF

    static func isPackage(_ installer: URL) -> Bool {
        installer.pathExtension.caseInsensitiveCompare(fileExtension) == .orderedSame
    }

    static func program(running installer: URL, arguments: [String], in wineprefix: URL) -> WindowsProgram {
        let folder = installer.deletingLastPathComponent()
        guard isPackage(installer) else {
            return WindowsProgram(executable: installer, arguments: arguments, workingDirectory: folder)
        }
        return WindowsProgram(
            executable: wineprefix.appending(path: installerProgram),
            arguments: ["/i", WineRuntime.hostDrivePath(of: installer)] + arguments, workingDirectory: folder)
    }

    static func succeeded(_ installer: URL, with exit: ProcessExit) -> Bool {
        isPackage(installer) && exit == .exited(code: restartNeededExitCode)
    }
}
