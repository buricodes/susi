import Foundation
import Testing

@testable import PrefixKit

struct PrivateUserFoldersTests {
    private let root: URL
    private let wineprefix: URL
    private let macDocuments: URL

    init() throws {
        root = FileManager.default.temporaryDirectory.appending(path: "PrivateUserFoldersTests-\(UUID().uuidString)")
        wineprefix = root.appending(path: "wine")
        macDocuments = root.appending(path: "MacDocuments")
        try FileManager.default.createDirectory(at: macDocuments, withIntermediateDirectories: true)
        try Data("mine".utf8).write(to: macDocuments.appending(path: "letter.txt"))
        let user = wineprefix.appending(path: "drive_c/users/someone")
        try FileManager.default.createDirectory(at: user, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(
            at: wineprefix.appending(path: "drive_c/users/Public/Documents"), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(
            at: user.appending(path: "Documents"), withDestinationURL: macDocuments)
    }

    @Test func replacesLinksToTheMacsFoldersWithPrivateOnesAndLeavesTheMacsFilesAlone() throws {
        try PrivateUserFolders.apply(in: wineprefix)
        let documents = wineprefix.appending(path: "drive_c/users/someone/Documents")
        #expect((try? FileManager.default.destinationOfSymbolicLink(atPath: documents.path)) == nil)
        #expect(try FileManager.default.contentsOfDirectory(atPath: documents.path) == [PrivateUserFolders.marker])
        #expect(try String(contentsOf: macDocuments.appending(path: "letter.txt"), encoding: .utf8) == "mine")
        for name in PrivateUserFolders.names {
            #expect(
                FileManager.default.fileExists(atPath: wineprefix.appending(path: "drive_c/users/someone/\(name)").path)
            )
        }
    }

    @Test func keepsWhatAGameSavedAndLeavesTheSharedUserAlone() throws {
        try PrivateUserFolders.apply(in: wineprefix)
        let save = wineprefix.appending(path: "drive_c/users/someone/Documents/save.dat")
        try Data("progress".utf8).write(to: save)
        try PrivateUserFolders.apply(in: wineprefix)
        #expect(try String(contentsOf: save, encoding: .utf8) == "progress")
        #expect(
            !FileManager.default.fileExists(atPath: wineprefix.appending(path: "drive_c/users/Public/Desktop").path))
    }
}
