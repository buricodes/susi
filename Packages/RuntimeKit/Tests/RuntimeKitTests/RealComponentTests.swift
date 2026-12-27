import CoreModels
import Foundation
import RuntimeKit
import Testing

struct RealComponentTests {
    private static let installation = ProcessInfo.processInfo.environment["RUNTIMEKIT_WINE"]
    private static let allowsDownloads = ProcessInfo.processInfo.environment["RUNTIMEKIT_DOWNLOADS"] == "1"

    @Test(
        .enabled(
            if: installation != nil && allowsDownloads,
            "Set RUNTIMEKIT_WINE and RUNTIMEKIT_DOWNLOADS=1 to download from Microsoft and install with Wine"))
    func installsTheVisualCPlusPlusRuntimeSoWineLoadsMicrosoftsLibrary() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "RuntimeKitTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let runtime = WineRuntime(installation: URL(filePath: try #require(Self.installation)))
        let prefix = root.appending(path: "prefix")
        try FileManager.default.createDirectory(at: prefix, withIntermediateDirectories: true)
        try await runtime.initialisePrefix(at: prefix)
        let component = WindowsComponent.named(.vcrun2022)
        let downloader = VerifiedDownloader(cacheFolder: root.appending(path: "Downloads"))
        var installers: [URL] = []
        for installer in component.installers {
            installers.append(try await downloader.file(for: installer))
        }

        try await runtime.installComponent(component, installers: installers, in: prefix)

        #expect(runtime.installedComponents(in: prefix) == [.vcrun2022])
        let check = ProcessCommand(
            executable: runtime.installation.appending(path: "bin/wine"),
            arguments: ["rundll32.exe", "msvcp140.dll,NotAFunction"],
            environment: ["WINEPREFIX": prefix.path, "WINEDEBUG": "+loaddll", "WINEDLLOVERRIDES": "mscoree,mshtml="])
        let result = try await FoundationProcessRunner().run(check, timeout: .seconds(120))
        let loaded = result.standardError.split(separator: "\n").filter { $0.contains(#"system32\\msvcp140.dll""#) }
        #expect(loaded.count == 1 && loaded.allSatisfy { $0.hasSuffix(": native") })
    }

    @Test(
        .enabled(
            if: installation != nil && allowsDownloads,
            "Set RUNTIMEKIT_WINE and RUNTIMEKIT_DOWNLOADS=1 to download from WineHQ and install with Wine"))
    func installsWineMonoSoDotNetStaysOn() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "RuntimeKitTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let runtime = WineRuntime(installation: URL(filePath: try #require(Self.installation)))
        let prefix = root.appending(path: "prefix")
        try FileManager.default.createDirectory(at: prefix, withIntermediateDirectories: true)
        try await runtime.initialisePrefix(at: prefix)
        let component = WindowsComponent.named(.wineMono)
        let downloader = VerifiedDownloader(cacheFolder: root.appending(path: "Downloads"))
        var packages: [URL] = []
        for installer in component.installers {
            packages.append(try await downloader.file(for: installer))
        }

        try await runtime.installComponent(component, installers: packages, in: prefix)

        #expect(runtime.installedComponents(in: prefix) == [.wineMono])
        let mono = prefix.appending(path: "drive_c/windows/mono/mono-2.0")
        #expect(FileManager.default.fileExists(atPath: mono.path))
    }
}
