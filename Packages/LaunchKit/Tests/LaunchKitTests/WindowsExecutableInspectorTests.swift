import Foundation
import Testing

@testable import LaunchKit

struct WindowsExecutableInspectorTests {
    private static func header(machine: [UInt8]) -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: 0x90)
        bytes[0] = 0x4D
        bytes[1] = 0x5A
        bytes[0x3C] = 0x80
        bytes.replaceSubrange(0x80..<0x86, with: [0x50, 0x45, 0, 0] + machine)
        return bytes
    }

    @Test func readsThirtyTwoBitPrograms() {
        #expect(WindowsExecutableInspector.architecture(inHeader: Self.header(machine: [0x4C, 0x01])) == .x86)
    }

    @Test func readsSixtyFourBitPrograms() {
        #expect(WindowsExecutableInspector.architecture(inHeader: Self.header(machine: [0x64, 0x86])) == .x64)
    }

    @Test(arguments: [[UInt8](), Array("#!/bin/sh".utf8), [0x4D, 0x5A] + [UInt8](repeating: 0xFF, count: 0x50)])
    func ignoresFilesThatAreNotWindowsPrograms(bytes: [UInt8]) {
        #expect(WindowsExecutableInspector.architecture(inHeader: bytes) == nil)
    }

    @Test(arguments: ["Game_Data", "UnityPlayer.dll", "Game.pck", "Engine"])
    func recognisesInstalledGames(marker: String) throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "InspectorTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder.appending(path: marker), withIntermediateDirectories: true)
        #expect(WindowsExecutableInspector.isInstalledGame(folder.appending(path: "Game.exe")))
    }

    @Test func treatsALoneProgramAsNotAnInstalledGame() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "InspectorTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data().write(to: folder.appending(path: "setup.exe"))
        #expect(WindowsExecutableInspector.isInstalledGame(folder.appending(path: "setup.exe")) == false)
    }

    @Test func inspectsTheRealFixtures() {
        let build = URL(filePath: #filePath).deletingLastPathComponent()
            .appending(path: "../../../../TestFixtures/WindowsPrograms/build").standardizedFileURL
        let fixture = build.appending(path: "console-hello.exe")
        guard FileManager.default.fileExists(atPath: fixture.path) else {
            return
        }
        #expect(WindowsExecutableInspector.inspect(fixture).architecture == .x64)
    }
}
