import Foundation
import Testing

@testable import LaunchKit

struct DLSSProgramsTests {
    @Test func findsProgramsOnlyInGamesThatIncludeDLSS() throws {
        let game = FileManager.default.temporaryDirectory.appending(path: "LaunchKitTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: game) }
        let binaries = game.appending(path: "Binaries")
        try FileManager.default.createDirectory(at: binaries, withIntermediateDirectories: true)
        try Data().write(to: binaries.appending(path: "Game.exe"))
        #expect(DLSSPrograms.names(in: game).isEmpty)
        try Data().write(to: game.appending(path: "NVNGX_DLSS.dll"))
        #expect(DLSSPrograms.names(in: game) == ["Game.exe"])
    }
}
