import Foundation
import RuntimeKit
import Synchronization

final class FakeProcessRunner: ProcessRunner {
    static let processStatus = URL(filePath: "/bin/ps")

    private let processList = Mutex("")
    private let exitCode: Int32
    private let recorded = Mutex<[ProcessCommand]>([])

    init(processList: String = "", exitCode: Int32 = 0) {
        self.exitCode = exitCode
        self.processList.withLock { $0 = processList }
    }

    var commands: [ProcessCommand] {
        recorded.withLock { $0 }
    }

    var requests: [ProcessCommand] {
        commands.filter { $0.executable != Self.processStatus }
    }

    func show(_ processList: String) {
        self.processList.withLock { $0 = processList }
    }

    func run(_ command: ProcessCommand, timeout: Duration) async throws -> ProcessResult {
        recorded.withLock { $0.append(command) }
        guard command.executable == Self.processStatus else {
            return ProcessResult(exitCode: exitCode)
        }
        return ProcessResult(exitCode: 0, standardOutput: processList.withLock { $0 })
    }
}

final class SteamPrefixFixture {
    let root: URL
    let wineprefix: URL

    init() throws {
        root = FileManager.default.temporaryDirectory.appending(path: "LaunchKitTests-\(UUID().uuidString)")
        wineprefix = root.appending(path: "wine")
        try FileManager.default.createDirectory(at: steamapps, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: root)
    }

    var client: URL {
        wineprefix.appending(path: "drive_c/Program Files (x86)/Steam")
    }

    var steamapps: URL {
        client.appending(path: "steamapps")
    }

    func gameFolder(_ name: String, in library: URL? = nil) -> URL {
        (library ?? client).appending(path: "steamapps/common/\(name)")
    }

    func addGame(
        appID: String, name: String, installdir: String, program: String? = "Game.exe", library: URL? = nil
    ) throws {
        let steamapps = (library ?? client).appending(path: "steamapps")
        try FileManager.default.createDirectory(at: steamapps, withIntermediateDirectories: true)
        let manifest = """
            "AppState"
            {
            \t"appid"\t\t"\(appID)"
            \t"name"\t\t"\(name)"
            \t"StateFlags"\t\t"4"
            \t"installdir"\t\t"\(installdir)"
            \t"InstalledDepots"
            \t{
            \t\t"1"\t{ "manifest" "123" }
            \t}
            }
            """
        try Data(manifest.utf8).write(to: steamapps.appending(path: "appmanifest_\(appID).acf"))
        if let program {
            let folder = gameFolder(installdir, in: library)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data().write(to: folder.appending(path: program))
        }
    }

    func writeLibraryFolders(_ paths: [String]) throws {
        let entries = paths.enumerated().map { index, path in
            "\t\"\(index)\"\n\t{\n\t\t\"path\"\t\t\"\(path.replacingOccurrences(of: "\\", with: "\\\\"))\"\n\t}"
        }
        let text = "\"libraryfolders\"\n{\n\(entries.joined(separator: "\n"))\n}\n"
        try Data(text.utf8).write(to: steamapps.appending(path: "libraryfolders.vdf"))
    }
}
