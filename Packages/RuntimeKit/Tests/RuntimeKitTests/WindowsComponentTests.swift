import CoreModels
import Foundation
import Synchronization
import Testing

@testable import RuntimeKit

struct WindowsComponentTests {
    private let fixture: WineInstallationFixture
    private let prefix: URL

    init() throws {
        fixture = try WineInstallationFixture()
        prefix = fixture.root.appending(path: "prefix")
        try FileManager.default.createDirectory(at: prefix, withIntermediateDirectories: true)
    }

    private func runtime(installerExitCode: Int32) -> (WineRuntime, FakeProcessRunner) {
        let runner = FakeProcessRunner { command in
            ProcessResult(exitCode: command.arguments.first?.hasSuffix(".exe") == true ? installerExitCode : 0)
        }
        return (WineRuntime(installation: fixture.installation, runner: runner), runner)
    }

    private var installers: [URL] {
        [URL(filePath: "/Downloads/VC_redist.x64.exe"), URL(filePath: "/Downloads/VC_redist.x86.exe")]
    }

    @Test func runsEachInstallerQuietlyThenPrefersMicrosoftsLibraries() async throws {
        let (runtime, runner) = runtime(installerExitCode: 0)
        try await runtime.installComponent(WindowsComponent.named(.vcrun2022), installers: installers, in: prefix)
        #expect(
            runner.commands.map(\.arguments) == [
                ["/Downloads/VC_redist.x64.exe", "/install", "/quiet", "/norestart"],
                ["/Downloads/VC_redist.x86.exe", "/install", "/quiet", "/norestart"],
                ["-w"],
                ["regedit", "/S", #"C:\windows\temp\susi-components.reg"#],
            ])
        let registry = try String(
            contentsOf: prefix.appending(path: "drive_c/windows/temp/susi-components.reg"), encoding: .utf8)
        #expect(registry.contains(#""msvcp140"="native,builtin""#))
        #expect(runtime.installedComponents(in: prefix) == [.vcrun2022])
    }

    @Test func treatsRestartRequiredAsSuccess() async throws {
        let (runtime, _) = runtime(installerExitCode: 3010)
        try await runtime.installComponent(WindowsComponent.named(.vcrun2022), installers: installers, in: prefix)
        #expect(runtime.installedComponents(in: prefix) == [.vcrun2022])
    }

    @Test func reportsAFailedInstallAndRecordsNothing() async throws {
        let (runtime, _) = runtime(installerExitCode: 1603)
        await #expect(throws: RuntimeError.self) {
            try await runtime.installComponent(WindowsComponent.named(.vcrun2022), installers: installers, in: prefix)
        }
        #expect(runtime.installedComponents(in: prefix).isEmpty)
    }

    @Test func installsWineMonoWithWindowsInstallerAndKeepsDotNetOn() async throws {
        let (runtime, runner) = runtime(installerExitCode: 0)
        let package = URL(filePath: "/Downloads/wine-mono-10.4.1-x86.msi")
        #expect(runtime.disabledAddOns(in: prefix) == "mscoree,mshtml=")
        try await runtime.installComponent(WindowsComponent.named(.wineMono), installers: [package], in: prefix)
        #expect(
            runner.commands.first?.arguments == ["msiexec", "/i", #"Z:\Downloads\wine-mono-10.4.1-x86.msi"#, "/qn"])
        #expect(runtime.installedComponents(in: prefix) == [.wineMono])
        #expect(runtime.disabledAddOns(in: prefix) == "mshtml=")
        let command = runtime.makeCommand(
            running: WindowsProgram(executable: URL(filePath: "/Game.exe")), prefix: prefix)
        #expect(command.environment["WINEDLLOVERRIDES"] == "mshtml=")
    }

    @Test func pinsEveryInstallerToItsPublisherOverHTTPS() throws {
        let publishers: [WindowsComponentID: String] = [
            .vcrun2022: WindowsComponent.microsoftHost, .wineMono: WindowsComponent.wineHQHost,
        ]
        for component in WindowsComponentID.allCases.map(WindowsComponent.named) {
            for installer in component.installers {
                #expect(URL(string: installer.address)?.host() == publishers[component.id])
                #expect(installer.address.hasPrefix("https://"))
                #expect(installer.sha256.wholeMatch(of: #/[0-9a-f]{64}/#) != nil)
            }
        }
    }
}

struct VerifiedDownloaderTests {
    private static let content = Data("installer".utf8)
    private static let address = "https://\(WindowsComponent.microsoftHost)/download/pr/x/setup.exe"
    private let root: URL

    init() throws {
        root = FileManager.default.temporaryDirectory.appending(path: "RuntimeKitTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    private func installer(address: String = address, sha256: String? = nil) throws -> WindowsComponent.Installer {
        let staged = root.appending(path: "hash-me")
        try Self.content.write(to: staged)
        return WindowsComponent.Installer(
            address: address, sha256: try sha256 ?? FileFingerprint.sha256(of: staged), arguments: [],
            successExitCodes: [0], kind: .program)
    }

    private func downloader(status: Int = 200) -> VerifiedDownloader {
        let root = root
        return VerifiedDownloader(cacheFolder: root.appending(path: "Downloads")) { url in
            let file = root.appending(path: "download-\(UUID().uuidString)")
            try Self.content.write(to: file)
            return (
                file,
                HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil) ?? URLResponse()
            )
        }
    }

    @Test func keepsAFileWithTheExpectedFingerprint() async throws {
        let file = try await downloader().file(for: try installer())
        #expect(try Data(contentsOf: file) == Self.content)
    }

    @Test func reusesAnAlreadyDownloadedFile() async throws {
        let installer = try installer()
        let first = try await downloader().file(for: installer)
        let second = try await VerifiedDownloader(cacheFolder: root.appending(path: "Downloads")) { _ in
            throw URLError(.notConnectedToInternet)
        }.file(for: installer)
        #expect(first == second)
    }

    @Test func deletesAFileWithTheWrongFingerprint() async throws {
        let wrong = try installer(sha256: String(repeating: "0", count: 64))
        await #expect(throws: RuntimeError.self) { try await downloader().file(for: wrong) }
        let cached =
            (try? FileManager.default.contentsOfDirectory(atPath: root.appending(path: "Downloads").path)) ?? []
        #expect(cached.isEmpty)
    }

    @Test(arguments: [
        "http://\(WindowsComponent.microsoftHost)/setup.exe", "https://example.com/setup.exe", "not a url",
    ])
    func refusesAddressesOutsideTheAllowedSite(address: String) async throws {
        let installer = try installer(address: address)
        await #expect(throws: RuntimeError.self) { try await downloader().file(for: installer) }
    }

    @Test func refusesAServerError() async throws {
        let installer = try installer()
        await #expect(throws: RuntimeError.self) { try await downloader(status: 404).file(for: installer) }
    }
}
