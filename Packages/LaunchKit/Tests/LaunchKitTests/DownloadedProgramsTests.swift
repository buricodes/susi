import Foundation
import Testing

@testable import LaunchKit

struct DownloadedProgramsTests {
    private let folder: URL

    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "DownloadedPrograms-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    @Test func listsOnlyWindowsProgramsAndNoMoreThanTheLimit() throws {
        for name in ["photo.jpg", "app.dmg", "Tool.MSI"] + (1...6).map({ "editor\($0)-setup.exe" }) {
            try Data("x".utf8).write(to: folder.appending(path: name))
        }
        try FileManager.default.createDirectory(
            at: folder.appending(path: "folder.exe"), withIntermediateDirectories: true)

        let found = try DownloadedPrograms.newest(in: folder)

        #expect(found.count == DownloadedPrograms.limit)
        #expect(found.allSatisfy { DownloadedPrograms.isProgram($0.file) && $0.bytes == 1 })
    }

    @Test func reportsAFolderItCannotRead() {
        #expect(throws: (any Error).self) { try DownloadedPrograms.newest(in: folder.appending(path: "missing")) }
    }

    @Test(arguments: [("setup.exe", true), ("Editor.msi", true), ("Editor.exe", false)])
    func tellsInstallersFromPrograms(name: String, isInstaller: Bool) throws {
        let file = folder.appending(path: name)
        try Data().write(to: file)
        #expect(WindowsExecutableInspector.inspect(file).isInstaller == isInstaller)
    }

    @Test func anInstalledGameIsNeverAnInstaller() throws {
        try Data().write(to: folder.appending(path: "UnityPlayer.dll"))
        #expect(!WindowsExecutableInspector.inspect(folder.appending(path: "Installer Tycoon.exe")).isInstaller)
    }

    @Test(arguments: [
        ("drive_c/Program Files/Krita (x64)/bin/krita.exe", "drive_c/Program Files/Krita (x64)"),
        ("drive_c/users/me/AppData/Local/Programs/Chat/app/Chat.exe", "drive_c/users/me/AppData/Local/Programs/Chat"),
        ("drive_c/users/me/AppData/Local/Chat/Chat.exe", "drive_c/users/me/AppData/Local/Chat"),
    ])
    func findsTheFolderAnAppWasInstalledIn(program: String, expected: String) throws {
        let file = folder.appending(path: program)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("1234".utf8).write(to: file)
        let found = try #require(InstalledProgramFinder.installFolder(of: file, in: folder))
        #expect(found.standardizedFileURL.path == folder.appending(path: expected).standardizedFileURL.path)
        #expect(InstalledProgramFinder.size(of: found) == 4)
    }

    @Test func findsNoInstallFolderOutsideTheEnvironment() {
        #expect(InstalledProgramFinder.installFolder(of: URL(filePath: "/Apps/Editor.exe"), in: folder) == nil)
    }
}
