import Foundation

public enum GameEngine: String, Sendable, Equatable {
    case unity
    case unreal
    case godot
}

public enum GraphicsAPI: String, Sendable, Equatable, Comparable {
    case direct3D9
    case direct3D11
    case direct3D12
    case vulkan
    case openGL

    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

public struct GameInspection: Sendable, Equatable {
    public let engine: GameEngine?
    public let graphicsAPIs: Set<GraphicsAPI>
    public let needsDotNet: Bool
    public let needsVisualCPlusPlus: Bool
}

public enum GameInspector {
    static let graphicsLibraries: [String: GraphicsAPI] = [
        "d3d9.dll": .direct3D9, "d3d10.dll": .direct3D11, "d3d10_1.dll": .direct3D11, "d3d11.dll": .direct3D11,
        "dxgi.dll": .direct3D11, "d3d12.dll": .direct3D12, "vulkan-1.dll": .vulkan, "opengl32.dll": .openGL,
    ]
    static let dotNetLibrary = "mscoree.dll"
    static let visualCPlusPlusLibraries = ["msvcp140.dll", "vcruntime140.dll", "vcruntime140_1.dll"]
    static let unityPlayer = "UnityPlayer.dll"
    static let unrealDirect3D12Folder = "D3D12"
    static let unrealProgramSuffix = "-shipping.exe"

    public static func inspect(_ program: URL) -> GameInspection {
        let folder = program.deletingLastPathComponent()
        let engine = engine(of: program)
        let modules = [program] + engineModules(engine, beside: program)
        let libraries = modules.reduce(into: Set<String>()) { $0.formUnion(PEImports.libraries(of: $1)) }
        var apis = Set(libraries.compactMap { graphicsLibraries[$0] })
        if apis.contains(.direct3D12), libraries.contains("d3d11.dll") == false, libraries.contains("dxgi.dll") {
            apis.remove(.direct3D11)
        }
        if engine == .unreal, hasDirect3D12Runtime(near: folder) {
            apis.insert(.direct3D12)
        }
        let bundled = Set(
            (try? FileManager.default.contentsOfDirectory(atPath: folder.path))?.map { $0.lowercased() } ?? [])
        return GameInspection(
            engine: engine, graphicsAPIs: apis, needsDotNet: libraries.contains(dotNetLibrary),
            needsVisualCPlusPlus: visualCPlusPlusLibraries.contains { libraries.contains($0) && !bundled.contains($0) })
    }

    public static func engine(of program: URL) -> GameEngine? {
        let folder = program.deletingLastPathComponent()
        let name = program.deletingPathExtension().lastPathComponent
        let siblings = Set((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? [])
        if siblings.contains(unityPlayer) || siblings.contains("\(name)_Data") {
            return .unity
        }
        if siblings.contains("\(name).pck") {
            return .godot
        }
        if program.lastPathComponent.lowercased().hasSuffix(unrealProgramSuffix) || siblings.contains("Engine") {
            return .unreal
        }
        return nil
    }

    private static func engineModules(_ engine: GameEngine?, beside program: URL) -> [URL] {
        engine == .unity ? [program.deletingLastPathComponent().appending(path: unityPlayer)] : []
    }

    private static func hasDirect3D12Runtime(near folder: URL) -> Bool {
        [folder, folder.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()]
            .contains { FileManager.default.fileExists(atPath: $0.appending(path: unrealDirect3D12Folder).path) }
    }
}
