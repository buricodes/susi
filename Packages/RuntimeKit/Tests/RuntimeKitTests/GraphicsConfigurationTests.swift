import CoreModels
import Foundation
import Testing

@testable import RuntimeKit

struct GraphicsConfigurationTests {
    private let fixture: WineInstallationFixture
    private let prefix: URL
    private let runner = FakeProcessRunner.healthyWine()

    init() throws {
        fixture = try WineInstallationFixture()
        for architecture in ["x86_64-windows", "i386-windows"] {
            let folder = fixture.installation.appending(path: "lib/dxmt/\(architecture)")
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            for library in ["d3d11", "dxgi", "d3d10core"] {
                try Data("dxmt \(architecture)".utf8).write(to: folder.appending(path: "\(library).dll"))
            }
        }
        prefix = fixture.root.appending(path: "prefix")
        try FileManager.default.createDirectory(at: prefix, withIntermediateDirectories: true)
    }

    private var runtime: WineRuntime {
        WineRuntime(installation: fixture.installation, runner: runner)
    }

    private func registry() throws -> String {
        try String(contentsOf: prefix.appending(path: "drive_c/windows/temp/susi-launch-settings.reg"), encoding: .utf8)
    }

    @Test func offersDXMTOnlyWhenTheRuntimeHasIt() throws {
        #expect(runtime.supportedGraphicsBackends == [.wined3d, .dxmt])
        let plain = try WineInstallationFixture()
        #expect(WineRuntime(installation: plain.installation, runner: runner).supportedGraphicsBackends == [.wined3d])
    }

    @Test func copiesDXMTIntoThePrefixWhenUsed() async throws {
        try await runtime.applyLaunchSettings(GraphicsConfiguration(defaultBackend: .dxmt), in: prefix)
        let system32 = prefix.appending(path: "drive_c/windows/system32/d3d11.dll")
        let syswow64 = prefix.appending(path: "drive_c/windows/syswow64/dxgi.dll")
        #expect(try String(contentsOf: system32, encoding: .utf8) == "dxmt x86_64-windows")
        #expect(try String(contentsOf: syswow64, encoding: .utf8) == "dxmt i386-windows")
    }

    @Test func setsTheDefaultBackendAndProgramOverrides() async throws {
        let configuration = GraphicsConfiguration(defaultBackend: .dxmt, programOverrides: ["launcher.exe": .wined3d])
        try await runtime.applyLaunchSettings(configuration, in: prefix)
        let text = try registry()
        #expect(text.contains(#"[HKEY_CURRENT_USER\Software\Wine\DllOverrides]\#r\#n"d3d11"="native""#))
        #expect(
            text.contains(
                #"[HKEY_CURRENT_USER\Software\Wine\AppDefaults\launcher.exe\DllOverrides]\#r\#n"d3d11"="builtin""#))
        #expect(runner.commands.last?.arguments == ["regedit", "/S", #"C:\windows\temp\susi-launch-settings.reg"#])
        #expect(runner.commands.last?.environment["WINEPREFIX"] == prefix.path)
    }

    @Test func switchesOffSoundOnlyForSteamItself() async throws {
        let configuration = GraphicsConfiguration(
            defaultBackend: .dxmt, programOverrides: ["steam.exe": .wined3d, "steamwebhelper.exe": .wined3d])
        try await runtime.applyLaunchSettings(configuration, in: prefix)
        let text = try registry()
        let steam = #"[HKEY_CURRENT_USER\Software\Wine\AppDefaults\steam.exe\DllOverrides]"#
        #expect(text.contains([steam, #""winecoreaudio.drv"="""#].joined(separator: "\r\n")))
        #expect(text.components(separatedBy: "winecoreaudio.drv").count == 2)
    }

    @Test func switchesOffDirect3D12ForDXMTProgramsSoGamesFallBackToDirect3D11() async throws {
        let configuration = GraphicsConfiguration(
            defaultBackend: .wined3d, programOverrides: ["Game-Win64-Shipping.exe": .dxmt])
        try await runtime.applyLaunchSettings(configuration, in: prefix)
        let text = try registry()
        let section = #"[HKEY_CURRENT_USER\Software\Wine\AppDefaults\Game-Win64-Shipping.exe\DllOverrides]"#
        let values = [
            #""d3d11"="native""#, #""dxgi"="native""#, #""d3d10core"="native""#, #""d3d12"="""#, #""d3d12core"="""#,
        ]
        #expect(text.contains(([section] + values).joined(separator: "\r\n")))
        #expect(text.contains(#"[HKEY_CURRENT_USER\Software\Wine\DllOverrides]"#))
        #expect(text.contains(#""d3d12"="builtin""#))
    }

    private func d3dmetalRuntime() throws -> WineRuntime {
        let marker = fixture.installation.appending(path: WineRuntime.d3dmetalSupportMarker)
        try FileManager.default.createDirectory(
            at: marker.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: marker)
        let libraries = D3DMetalLibraries(folder: fixture.root.appending(path: "D3DMetal"))
        for path in D3DMetalLibraries.requiredRelativePaths {
            let file = libraries.folder.appending(path: path)
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: file)
        }
        return WineRuntime(installation: fixture.installation, runner: runner, d3dmetal: libraries)
    }

    @Test func putsD3DMetalFirstOnlyWhenUsedAndThenGivesWinesOwnChoicesDXMT() async throws {
        let runtime = try d3dmetalRuntime()
        let steam = #"[HKEY_CURRENT_USER\Software\Wine\AppDefaults\steam.exe\DllOverrides]"#
        let program = WindowsProgram(executable: URL(filePath: "/Game.exe"))
        try await runtime.applyLaunchSettings(
            GraphicsConfiguration(
                defaultBackend: .dxmt, programOverrides: ["steam.exe": .wined3d, "Game.exe": .d3dmetal]),
            in: prefix)
        #expect(try registry().contains(steam + "\r\n" + #""d3d11"="native""#))
        #expect(runtime.makeCommand(running: program, prefix: prefix).environment["WINEDLLPATH_PREPEND"] != nil)

        try await runtime.applyLaunchSettings(
            GraphicsConfiguration(defaultBackend: .dxmt, programOverrides: ["steam.exe": .wined3d]), in: prefix)
        #expect(try registry().contains(steam + "\r\n" + #""d3d11"="builtin""#))
        #expect(runtime.makeCommand(running: program, prefix: prefix).environment["WINEDLLPATH_PREPEND"] == nil)
    }

    @Test func givesD3DMetalOnlyToItsProgramsWhenTheRuntimeCanDoThat() async throws {
        let runtime = try d3dmetalRuntime()
        let marker = fixture.installation.appending(path: WineRuntime.perProgramD3DMetalMarker)
        try Data().write(to: marker)
        let launcher = #"[HKEY_CURRENT_USER\Software\Wine\AppDefaults\Launcher.exe\DllOverrides]"#
        let program = WindowsProgram(executable: URL(filePath: "/Game.exe"))
        try await runtime.applyLaunchSettings(
            GraphicsConfiguration(
                defaultBackend: .dxmt,
                programOverrides: ["Launcher.exe": .wined3d, "SocialClubHelper.exe": .d3dmetal, "RDR2.exe": .d3dmetal]),
            in: prefix)
        #expect(try registry().contains(launcher + "\r\n" + #""d3d11"="builtin""#))
        let environment = runtime.makeCommand(running: program, prefix: prefix).environment
        #expect(environment["WINEDLLPATH_PREPEND_PROGRAMS"] == "RDR2.exe:SocialClubHelper.exe")
        #expect(environment["WINEDLLPATH_PREPEND"] != nil)

        try await runtime.applyLaunchSettings(GraphicsConfiguration(defaultBackend: .d3dmetal), in: prefix)
        let everything = runtime.makeCommand(running: program, prefix: prefix).environment
        #expect(everything["WINEDLLPATH_PREPEND_PROGRAMS"] == nil)
        #expect(everything["WINEDLLPATH_PREPEND"] != nil)
    }

    @Test func switchesOffWinesCrashDialog() async throws {
        try await runtime.applyLaunchSettings(GraphicsConfiguration(defaultBackend: .wined3d), in: prefix)
        #expect(
            try registry().contains(#"[HKEY_CURRENT_USER\Software\Wine\WineDbg]\#r\#n"ShowCrashDialog"=dword:00000000"#)
        )
    }

    @Test func removesOverridesFromThePreviousLaunch() async throws {
        try await runtime.applyLaunchSettings(
            GraphicsConfiguration(defaultBackend: .dxmt, programOverrides: ["launcher.exe": .wined3d]), in: prefix)
        try await runtime.applyLaunchSettings(GraphicsConfiguration(defaultBackend: .dxmt), in: prefix)
        let text = try registry()
        #expect(text.contains(#"[-HKEY_CURRENT_USER\Software\Wine\AppDefaults\launcher.exe\DllOverrides]"#))
        #expect(!text.contains(#"[HKEY_CURRENT_USER\Software\Wine\AppDefaults\launcher.exe"#))
    }

    @Test func refusesBackendsTheRuntimeLacks() async throws {
        await #expect(throws: RuntimeError.unsupportedGraphicsBackend(.d3dmetal)) {
            try await runtime.applyLaunchSettings(GraphicsConfiguration(defaultBackend: .d3dmetal), in: prefix)
        }
    }

    @Test(arguments: ["../evil.exe", "a]b.exe", "game.dll", "x\"y.exe"])
    func refusesUnsafeProgramNames(name: String) async throws {
        await #expect(throws: RuntimeError.unsafeProgramName(name)) {
            try await runtime.applyLaunchSettings(
                GraphicsConfiguration(defaultBackend: .dxmt, programOverrides: [name: .wined3d]), in: prefix)
        }
    }
}
