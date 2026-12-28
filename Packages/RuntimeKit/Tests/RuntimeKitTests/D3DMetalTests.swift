import Foundation
import Testing

@testable import RuntimeKit

struct D3DMetalTests {
    private let fixture: WineInstallationFixture
    private let mountPoint: URL
    private let destination: URL

    init() throws {
        fixture = try WineInstallationFixture()
        mountPoint = fixture.root.appending(path: "Volume")
        destination = fixture.root.appending(path: "Support/D3DMetal")
        try FileManager.default.createDirectory(
            at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
    }

    private func makeToolkitVolume(leavingOut missing: String? = nil, adding extra: [String] = []) throws {
        let redist = mountPoint.appending(path: D3DMetalImporter.redistributablesFolder)
        let paths =
            D3DMetalLibraries.requiredRelativePaths + ["wine/x86_64-windows/dxgi.dll", "wine/x86_64-unix/nvapi64.so"]
        for path in Set(paths + extra) where path != missing {
            let file = redist.appending(path: path)
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(path.utf8).write(to: file)
        }
        try Data("licence".utf8).write(to: mountPoint.appending(path: D3DMetalLibraries.licenceName))
    }

    private func importer(signatureValid: Bool = true) -> D3DMetalImporter {
        D3DMetalImporter(runner: FakeProcessRunner { _ in ProcessResult(exitCode: 0) }) { framework in
            guard signatureValid else {
                throw RuntimeError.d3dmetalImportFailed(reason: "\(framework.lastPathComponent) not signed by Apple")
            }
        }
    }

    private func markD3DMetalSupport() throws {
        let marker = fixture.installation.appending(path: WineRuntime.d3dmetalSupportMarker)
        try FileManager.default.createDirectory(
            at: marker.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: marker)
    }

    private func command(_ runtime: WineRuntime) -> ProcessCommand {
        runtime.makeCommand(running: WindowsProgram(executable: URL(filePath: "/Game.exe")), prefix: fixture.root)
    }

    @Test func copiesTheDirectXLibrariesAndTheLicenceButNotTheNVIDIAImitation() throws {
        try makeToolkitVolume()
        let libraries = try importer().copyLibraries(from: mountPoint, into: destination)
        #expect(libraries.isComplete)
        #expect(FileManager.default.fileExists(atPath: destination.appending(path: "License.rtf").path))
        #expect(
            FileManager.default.fileExists(atPath: destination.appending(path: "wine/x86_64-windows/dxgi.dll").path))
        #expect(!libraries.hasDLSS)
        for nvidia in ["wine/x86_64-windows/nvapi64.dll", "wine/x86_64-unix/nvapi64.so"] {
            #expect(!FileManager.default.fileExists(atPath: destination.appending(path: nvidia).path))
        }
    }

    @Test func givesDLSSItsOwnFolderAndUsesItOnlyForLaunchesThatAskForIt() async throws {
        try makeToolkitVolume(adding: Array(D3DMetalLibraries.dlssRelativePaths.keys))
        try markD3DMetalSupport()
        let libraries = try importer().copyLibraries(from: mountPoint, into: destination)
        #expect(libraries.hasDLSS)
        let ngx = destination.appending(path: "dlss/x86_64-windows/nvngx.dll")
        #expect(try String(contentsOf: ngx, encoding: .utf8) == "wine/x86_64-windows/nvngx-on-metalfx.dll")

        let runtime = WineRuntime(
            installation: fixture.installation, runner: FakeProcessRunner.healthyWine(), d3dmetal: libraries)
        let registry = fixture.root.appending(path: "drive_c/windows/temp/susi-launch-settings.reg")
        let game = #"AppDefaults\Game.exe\DllOverrides]"#
        try await runtime.applyLaunchSettings(
            GraphicsConfiguration(defaultBackend: .d3dmetal, dlssPrograms: ["Game.exe"]), in: fixture.root)
        let withDLSS = try String(contentsOf: registry, encoding: .utf8)
        #expect(withDLSS.contains("\"nvapi64\"=\"\"\r\n\"nvngx\"=\"\"\r\n"))
        #expect(withDLSS.contains(game))
        #expect(withDLSS.contains("\"nvapi64\"=\"builtin\"\r\n\"nvngx\"=\"builtin\"\r\n"))
        let paths = ["wine", "dlss"].map { destination.appending(path: $0).path }
        #expect(command(runtime).environment["WINEDLLPATH_PREPEND"] == paths.joined(separator: ":"))
        #expect(command(runtime).environment["D3DM_ENABLE_METALFX"] == "1")

        try await runtime.applyLaunchSettings(GraphicsConfiguration(defaultBackend: .d3dmetal), in: fixture.root)
        let withoutDLSS = try String(contentsOf: registry, encoding: .utf8)
        #expect(withoutDLSS.contains("\"nvapi64\"=-\r\n\"nvngx\"=-\r\n"))
        #expect(withoutDLSS.contains("[-HKEY_CURRENT_USER\\Software\\Wine\\" + game))
        #expect(command(runtime).environment["WINEDLLPATH_PREPEND"] == paths[0])
        #expect(command(runtime).environment["D3DM_ENABLE_METALFX"] == nil)
    }

    @Test func refusesAFrameworkNotSignedByAppleAndCopiesNothing() throws {
        try makeToolkitVolume()
        #expect(throws: RuntimeError.self) {
            try importer(signatureValid: false).copyLibraries(from: mountPoint, into: destination)
        }
        #expect(!FileManager.default.fileExists(atPath: destination.path))
    }

    @Test func refusesAnIncompleteToolkitAndLeavesNoHalfCopy() throws {
        try makeToolkitVolume(leavingOut: "wine/x86_64-windows/d3d12.dll")
        #expect(throws: RuntimeError.self) { try importer().copyLibraries(from: mountPoint, into: destination) }
        let leftovers = try FileManager.default.contentsOfDirectory(
            atPath: destination.deletingLastPathComponent().path)
        #expect(leftovers.isEmpty)
    }

    @Test func replacesAnEarlierImport() throws {
        try makeToolkitVolume()
        _ = try importer().copyLibraries(from: mountPoint, into: destination)
        try Data("old".utf8).write(to: destination.appending(path: "stale.txt"))
        _ = try importer().copyLibraries(from: mountPoint, into: destination)
        #expect(!FileManager.default.fileExists(atPath: destination.appending(path: "stale.txt").path))
    }

    @Test func mountsTheDiskImageReadOnlyAndAlwaysDetachesIt() async throws {
        let runner = FakeProcessRunner { _ in ProcessResult(exitCode: 0) }
        let importer = D3DMetalImporter(runner: runner) { _ in }
        await #expect(throws: RuntimeError.self) {
            try await importer.importLibraries(from: URL(filePath: "/Downloads/toolkit.dmg"), into: destination)
        }
        let arguments = runner.commands.map(\.arguments)
        #expect(arguments.first?.prefix(4) == ["attach", "-readonly", "-nobrowse", "-noautoopen"])
        #expect(arguments.first?.last == "/Downloads/toolkit.dmg")
        #expect(arguments.last?.first == "detach")
    }

    @Test func d3dmetalRuntimesUseOpenGLForWinesOwnDirect3DAndTheImportedD3DMetal() throws {
        try makeToolkitVolume()
        let libraries = try importer().copyLibraries(from: mountPoint, into: destination)
        let plain = command(WineRuntime(installation: fixture.installation, d3dmetal: libraries))
        #expect(plain.environment["WINEDLLPATH_PREPEND"] == nil)
        #expect(plain.environment["WINE_D3D_CONFIG"] == nil)
        #expect(plain.environment["WINEMSYNC"] == nil)

        try markD3DMetalSupport()
        let unused = command(WineRuntime(installation: fixture.installation, d3dmetal: libraries))
        #expect(unused.environment["WINEDLLPATH_PREPEND"] == nil)
        #expect(unused.environment["WINEMSYNC"] == "1")
        try Data().write(to: fixture.root.appending(path: WineLaunchSettings.d3dmetalMarker))
        let supported = command(WineRuntime(installation: fixture.installation, d3dmetal: libraries))
        #expect(supported.environment["WINE_D3D_CONFIG"] == "renderer=gl")
        #expect(supported.environment["WINEMSYNC"] == "1")
        #expect(supported.environment["WINEDLLPATH_PREPEND"] == destination.appending(path: "wine").path)
        #expect(supported.environment["WINEDLLPATH"] == nil)
        #expect(
            supported.environment["CX_APPLEGPTK_LIBD3DSHARED_PATH"]
                == destination.appending(path: "external/libd3dshared.dylib").path)
        let withoutToolkit = command(WineRuntime(installation: fixture.installation))
        #expect(withoutToolkit.environment["WINEDLLPATH_PREPEND"] == nil)
    }

    @Test func runtimesWithTheVulkanRendererMarkerKeepWinesVulkanRenderer() throws {
        try markD3DMetalSupport()
        let marker = fixture.installation.appending(path: WineRuntime.vulkanRendererMarker)
        try Data().write(to: marker)
        let launch = command(WineRuntime(installation: fixture.installation))
        #expect(launch.environment["WINE_D3D_CONFIG"] == nil)
        #expect(launch.environment["WINEMSYNC"] == "1")
    }

    @Test func markedRuntimesAdvertiseAVXAndAllowDotNetCodeUnderRosetta() throws {
        let plain = command(WineRuntime(installation: fixture.installation))
        #expect(plain.environment["ROSETTA_ADVERTISE_AVX"] == nil)
        #expect(plain.environment["DOTNET_EnableWriteXorExecute"] == nil)

        try markD3DMetalSupport()
        let marked = command(WineRuntime(installation: fixture.installation))
        #expect(marked.environment["ROSETTA_ADVERTISE_AVX"] == "1")
        #expect(marked.environment["DOTNET_EnableWriteXorExecute"] == "0")
    }
}

struct RealD3DMetalImportTests {
    private static let diskImage = ProcessInfo.processInfo.environment["RUNTIMEKIT_GPTK_DMG"]

    @Test(.enabled(if: diskImage != nil, "Set RUNTIMEKIT_GPTK_DMG to Apple's Game Porting Toolkit disk image"))
    func importsD3DMetalFromApplesDiskImage() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "RuntimeKitTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let libraries = try await D3DMetalImporter().importLibraries(
            from: URL(filePath: try #require(Self.diskImage)), into: root.appending(path: "D3DMetal"))
        #expect(libraries.isComplete)
        #expect(libraries.hasDLSS)
        try D3DMetalImporter.verifyAppleSignature(of: libraries.folder.appending(path: "external/D3DMetal.framework"))
    }

    @Test func refusesAFrameworkThatIsNotApples() throws {
        let fake = FileManager.default.temporaryDirectory.appending(
            path: "Fake-\(UUID().uuidString)/D3DMetal.framework")
        defer { try? FileManager.default.removeItem(at: fake.deletingLastPathComponent()) }
        try FileManager.default.createDirectory(at: fake, withIntermediateDirectories: true)
        #expect(throws: RuntimeError.self) { try D3DMetalImporter.verifyAppleSignature(of: fake) }
    }
}
