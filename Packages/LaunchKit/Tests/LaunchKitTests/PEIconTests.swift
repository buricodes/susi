import Foundation
import Testing

@testable import LaunchKit

struct PEIconTests {
    private static let fixtures = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../../TestFixtures/WindowsPrograms/build").standardizedFileURL
    private static let installation = ProcessInfo.processInfo.environment["RUNTIMEKIT_WINE"]

    @Test func findsNoIconInAProgramWithoutOne() throws {
        let program = Self.fixtures.appending(path: "gui-window.exe")
        try #require(FileManager.default.fileExists(atPath: program.path), "Run make fixtures first")
        #expect(PEIcon.icoData(of: program) == nil)
    }

    @Test(arguments: [Data(), Data("MZ".utf8), Data([0x4D, 0x5A] + [UInt8](repeating: 0xFF, count: 8192))])
    func findsNoIconInFilesThatAreNotWindowsPrograms(_ bytes: Data) throws {
        let file = FileManager.default.temporaryDirectory.appending(path: "PEIconTests-\(UUID().uuidString).exe")
        defer { try? FileManager.default.removeItem(at: file) }
        try bytes.write(to: file)
        #expect(PEIcon.icoData(of: file) == nil)
    }

    @Test(.enabled(if: installation != nil, "Set RUNTIMEKIT_WINE to read the icon of Wine's own Notepad"))
    func readsTheIconOfARealProgram() throws {
        let notepad = URL(filePath: try #require(Self.installation)).appending(
            path: "lib/wine/x86_64-windows/notepad.exe")
        let data = try #require(PEIcon.icoData(of: notepad))
        #expect(Array(data.prefix(4)) == [0, 0, 1, 0])
        #expect(data.count > 1000)
    }
}
