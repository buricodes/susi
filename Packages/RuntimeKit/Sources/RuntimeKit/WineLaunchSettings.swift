import CoreModels
import Foundation

struct WineLaunchSettings {
    static let direct3DLibraries = ["d3d11", "dxgi", "d3d10core"]
    static let dxmtFolder = "lib/dxmt"
    static let windowsFolders = [
        "x86_64-windows": "drive_c/windows/system32", "i386-windows": "drive_c/windows/syswow64",
    ]
    static let registry = WineRegistryFile(name: "susi-launch-settings.reg")
    static let crashDialogSetting = [
        #"[HKEY_CURRENT_USER\Software\Wine\WineDbg]"#, #""ShowCrashDialog"=dword:00000000"#, "",
    ]
    static let silentPrograms = ["steam.exe"]
    static let soundDriver = "winecoreaudio.drv"
    static let programListFile = ".susi-graphics-programs"
    static let d3dmetalMarker = ".susi-d3dmetal"
    static let dlssMarker = ".susi-dlss"
    static let dlssLibraries = D3DMetalLibraries.dlssLibraries.values.sorted()
    static let overrideModes: [GraphicsBackend: String] = [.wined3d: "builtin", .dxmt: "native", .d3dmetal: "builtin"]
    static let direct3D12Libraries = ["d3d12", "d3d12core"]
    static let direct3D12Modes: [GraphicsBackend: String] = [.wined3d: "builtin", .dxmt: "", .d3dmetal: "builtin"]

    let installation: URL
    let prefix: URL

    static func dxmtAvailable(in installation: URL) -> Bool {
        FileManager.default.fileExists(atPath: installation.appending(path: dxmtFolder).path)
    }

    func copyDXMT() throws {
        for (architecture, folder) in Self.windowsFolders {
            let source = installation.appending(path: "\(Self.dxmtFolder)/\(architecture)")
            let destination = prefix.appending(path: folder)
            try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
            for library in Self.direct3DLibraries {
                let target = destination.appending(path: "\(library).dll")
                try? FileManager.default.removeItem(at: target)
                try FileManager.default.copyItem(at: source.appending(path: "\(library).dll"), to: target)
            }
        }
    }

    func writeRegistryFile(for configuration: GraphicsConfiguration) throws {
        let previousPrograms =
            (try? String(contentsOf: prefix.appending(path: Self.programListFile), encoding: .utf8))?
            .split(separator: "\n").map(String.init).filter(GraphicsConfiguration.isSafeProgramName) ?? []
        var lines = Self.crashDialogSetting + WindowsFonts.registration(in: prefix)
        lines += previousPrograms.flatMap {
            [#"[-HKEY_CURRENT_USER\Software\Wine\AppDefaults\\#($0)\DllOverrides]"#, ""]
        }
        lines += section(
            #"[HKEY_CURRENT_USER\Software\Wine\DllOverrides]"#, backend: configuration.defaultBackend,
            dlssValue: configuration.dlssPrograms.isEmpty ? "-" : #""""#)
        let programNames = configuration.dlssPrograms.union(configuration.programOverrides.keys).sorted()
        for program in programNames {
            lines += section(
                Self.programOverridesKey(program),
                backend: configuration.programOverrides[program] ?? configuration.defaultBackend,
                dlssValue: configuration.dlssPrograms.contains(program) ? #""builtin""# : nil)
        }
        lines += Self.silentPrograms.flatMap {
            [Self.programOverridesKey($0), #""\#(Self.soundDriver)"="""#, ""]
        }
        try Self.registry.write(lines, in: prefix)
        try Data(programNames.joined(separator: "\n").utf8).write(
            to: prefix.appending(path: Self.programListFile), options: .atomic)
    }

    private static func programOverridesKey(_ program: String) -> String {
        #"[HKEY_CURRENT_USER\Software\Wine\AppDefaults\\#(program)\DllOverrides]"#
    }

    private func section(_ key: String, backend: GraphicsBackend, dlssValue: String?) -> [String] {
        let mode = Self.overrideModes[backend] ?? "builtin"
        let direct3D12Mode = Self.direct3D12Modes[backend] ?? "builtin"
        return [key] + Self.direct3DLibraries.map { "\"\($0)\"=\"\(mode)\"" }
            + Self.direct3D12Libraries.map { "\"\($0)\"=\"\(direct3D12Mode)\"" }
            + (dlssValue.map { value in Self.dlssLibraries.map { "\"\($0)\"=\(value)" } } ?? []) + [""]
    }
}
