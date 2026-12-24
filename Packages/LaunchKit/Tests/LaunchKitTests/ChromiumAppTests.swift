import Foundation
import LaunchKit
import Testing

struct ChromiumAppTests {
    private let folder = FileManager.default.temporaryDirectory
        .appending(path: "ChromiumAppTests-\(UUID().uuidString)", directoryHint: .isDirectory)

    private func write(_ files: [String]) throws {
        for file in files {
            let url = folder.appending(path: file)
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: url)
        }
    }

    @Test(arguments: [["icudtl.dat", "resources.pak"], ["app-1.2/icudtl.dat", "app-1.2/resources.pak"]])
    func recognisesChromiumBesideTheProgramOrInItsVersionFolder(_ files: [String]) throws {
        try write(["Chat.exe"] + files)
        #expect(ChromiumApp.isChromiumApp(folder.appending(path: "Chat.exe")))
    }

    @Test(arguments: [["icudtl.dat"], ["other/icudtl.dat", "other/resources.pak"]])
    func ignoresProgramsWithoutChromium(_ files: [String]) throws {
        try write(["Editor.exe"] + files)
        #expect(!ChromiumApp.isChromiumApp(folder.appending(path: "Editor.exe")))
        #expect(!ChromiumApp.isChromiumApp(folder.appending(path: "missing/Editor.exe")))
    }

    @Test func addsTheGraphicsOptionOnceAndOnlyWithDXMT() {
        let option = "--in-process-gpu"
        #expect(ChromiumApp.launchArguments(["--dev"], backend: .dxmt) == ["--dev", option])
        #expect(ChromiumApp.launchArguments([option], backend: .dxmt) == [option])
        #expect(ChromiumApp.launchArguments([], backend: .wined3d).isEmpty)
    }
}
