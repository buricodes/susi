import Foundation
import Testing

@testable import PrefixKit

struct WindowsUserFolderTests {
    private let wineprefix = FileManager.default.temporaryDirectory.appending(
        path: "WindowsUserFolderTests-\(UUID().uuidString)")

    private func makeUsers(_ names: [String]) throws {
        for name in names {
            try FileManager.default.createDirectory(
                at: wineprefix.appending(path: "drive_c/users/\(name)"), withIntermediateDirectories: true)
        }
    }

    @Test func opensTheOnlyWindowsUser() throws {
        try makeUsers(["Public", "someone"])
        #expect(WindowsUserFolder.location(in: wineprefix)?.lastPathComponent == "someone")
    }

    @Test func opensTheUsersFolderWhenThereAreSeveral() throws {
        try makeUsers(["Public", "someone", "crossover"])
        #expect(WindowsUserFolder.location(in: wineprefix)?.lastPathComponent == "users")
    }

    @Test func findsNothingWithoutAnEnvironment() {
        #expect(WindowsUserFolder.location(in: wineprefix) == nil)
    }
}
