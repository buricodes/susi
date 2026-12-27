import CoreModels
import Foundation
import Testing

@testable import RuntimeKit

struct RuntimeInstallerTests {
    private let root: URL
    private let runtimes: URL

    init() throws {
        root = FileManager.default.temporaryDirectory.appending(path: "RuntimeInstallerTests-\(UUID().uuidString)")
        runtimes = root.appending(path: "Runtimes")
        try FileManager.default.createDirectory(at: runtimes, withIntermediateDirectories: true)
    }

    private func pack(_ entries: [String], named name: String = "wine-test") throws -> (URL, RuntimeRelease) {
        let source = root.appending(path: "source-\(UUID().uuidString)")
        for entry in entries {
            let file = source.appending(path: entry)
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data("#!/bin/sh\n".utf8).write(to: file)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
        }
        let archive = root.appending(path: "\(name)-\(UUID().uuidString).tar.xz")
        let tar = Process()
        tar.executableURL = URL(filePath: "/usr/bin/tar")
        tar.arguments =
            ["-C", source.path, "-cJf", archive.path] + Set(entries.map { String($0.split(separator: "/")[0]) })
        try tar.run()
        tar.waitUntilExit()
        let release = RuntimeRelease(
            name: name, wineVersion: "11.0", sha256: try FileFingerprint.sha256(of: archive), bytes: 1)
        return (archive, release)
    }

    @Test func installsACheckedArchiveIntoTheRuntimesFolder() async throws {
        let (archive, release) = try pack(["wine-test/bin/wine", "wine-test/bin/wineserver"])
        let installed = try await RuntimeInstaller().install(archive, as: release, into: runtimes)
        #expect(installed == runtimes.appending(path: "wine-test", directoryHint: .isDirectory))
        #expect(WineRuntimeDetector.isWineInstallation(installed))
        #expect(try FileManager.default.contentsOfDirectory(atPath: runtimes.path) == ["wine-test"])
    }

    @Test func refusesAnArchiveWithTheWrongFingerprint() async throws {
        let (archive, release) = try pack(["wine-test/bin/wine", "wine-test/bin/wineserver"])
        let wrong = RuntimeRelease(
            name: release.name, wineVersion: "11.0", sha256: String(repeating: "0", count: 64), bytes: 1)
        await #expect(throws: RuntimeError.self) {
            try await RuntimeInstaller().install(archive, as: wrong, into: runtimes)
        }
        #expect(try FileManager.default.contentsOfDirectory(atPath: runtimes.path).isEmpty)
    }

    @Test func refusesArchivesThatHoldAnythingElseAndLeavesNothingBehind() async throws {
        let (extra, release) = try pack(["wine-test/bin/wine", "wine-test/bin/wineserver", "other/file"])
        await #expect(throws: RuntimeError.self) {
            try await RuntimeInstaller().install(extra, as: release, into: runtimes)
        }
        let (noWine, emptyRelease) = try pack(["wine-test/readme"])
        await #expect(throws: RuntimeError.self) {
            try await RuntimeInstaller().install(noWine, as: emptyRelease, into: runtimes)
        }
        #expect(try FileManager.default.contentsOfDirectory(atPath: runtimes.path).isEmpty)
    }

    @Test func neverWritesOutsideItsFolder() async throws {
        let archive = root.appending(path: "escape.tar.xz")
        let script = """
            import io, sys, tarfile
            with tarfile.open(sys.argv[1], "w:xz") as tar:
                for name in ("wine-test/bin/wine", "wine-test/bin/wineserver", "../escaped"):
                    info = tarfile.TarInfo(name); data = b"x"; info.size = len(data)
                    tar.addfile(info, io.BytesIO(data))
            """
        let scriptFile = root.appending(path: "make-escape.py")
        try Data(script.utf8).write(to: scriptFile)
        let python = Process()
        python.executableURL = URL(filePath: "/usr/bin/python3")
        python.arguments = ["-I", scriptFile.path, archive.path]
        try python.run()
        python.waitUntilExit()
        let release = RuntimeRelease(
            name: "wine-test", wineVersion: "11.0", sha256: try FileFingerprint.sha256(of: archive), bytes: 1)
        _ = try? await RuntimeInstaller().install(archive, as: release, into: runtimes)
        #expect(!FileManager.default.fileExists(atPath: root.appending(path: "escaped").path))
        #expect(!FileManager.default.fileExists(atPath: runtimes.appending(path: "escaped").path))
    }

    @Test func neverReplacesAnInstalledRuntime() async throws {
        let (archive, release) = try pack(["wine-test/bin/wine", "wine-test/bin/wineserver"])
        try FileManager.default.createDirectory(
            at: runtimes.appending(path: "wine-test"), withIntermediateDirectories: true)
        await #expect(throws: RuntimeError.self) {
            try await RuntimeInstaller().install(archive, as: release, into: runtimes)
        }
    }

    @Test func readsOnlySafeCatalogueEntries() throws {
        let sha = String(repeating: "a", count: 64)
        let json = """
            [
              {"name": "wine-good", "wineVersion": "11.0", "sha256": "\(sha)", "bytes": 5,
               "address": "https://github.com/example/wine-good.tar.xz"},
              {"name": "wine-local", "wineVersion": "11.0", "sha256": "\(sha)", "bytes": 5},
              {"name": "../escape", "wineVersion": "11.0", "sha256": "\(sha)", "bytes": 5},
              {"name": "wine-short", "wineVersion": "11.0", "sha256": "abc", "bytes": 5},
              {"name": "wine-http", "wineVersion": "11.0", "sha256": "\(sha)", "bytes": 5, "address": "http://x/y"}
            ]
            """
        try Data(json.utf8).write(to: root.appending(path: RuntimeRelease.catalogueName))
        #expect(RuntimeRelease.catalogue(in: root).map(\.name) == ["wine-good", "wine-local"])
    }
}
