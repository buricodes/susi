import CoreModels
import Foundation

extension WineRuntime {
    static let perProgramD3DMetalMarker = "share/susi/d3dmetal-per-program"
    static let libraryPathPrograms = "WINEDLLPATH_PREPEND_PROGRAMS"

    public var supportsPerProgramD3DMetal: Bool {
        FileManager.default.fileExists(atPath: installation.appending(path: Self.perProgramD3DMetalMarker).path)
    }

    var keepsVulkanRenderer: Bool {
        FileManager.default.fileExists(atPath: installation.appending(path: Self.vulkanRendererMarker).path)
    }

    public func usesD3DMetal(in prefix: URL) -> Bool {
        usesD3DMetal
            && FileManager.default.fileExists(atPath: prefix.appending(path: WineLaunchSettings.d3dmetalMarker).path)
    }

    func d3dmetalPrograms(for configuration: GraphicsConfiguration) -> [String]? {
        guard usesD3DMetal, configuration.backends.contains(.d3dmetal) else {
            return nil
        }
        guard supportsPerProgramD3DMetal, configuration.defaultBackend != .d3dmetal else {
            return []
        }
        return configuration.programOverrides.filter { $0.value == .d3dmetal }.keys.sorted()
    }

    func d3dmetalEnvironment(in prefix: URL) -> [String: String] {
        let marker = prefix.appending(path: WineLaunchSettings.d3dmetalMarker)
        guard usesD3DMetal, let d3dmetal, let listed = try? String(contentsOf: marker, encoding: .utf8) else {
            return [:]
        }
        var environment = [
            Self.libraryPathFirst: d3dmetal.libraryPath.path, Self.rosettaCodeRegions: d3dmetal.sharedLibrary.path,
        ]
        let programs = listed.split(separator: "\n").map(String.init).filter(GraphicsConfiguration.isSafeProgramName)
        if !programs.isEmpty {
            environment[Self.libraryPathPrograms] = programs.joined(separator: ":")
        }
        return environment
    }
}
