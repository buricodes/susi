import Foundation

public struct D3DMetalLibraries: Sendable, Equatable {
    static let wineFolder = "wine"
    static let externalFolder = "external"
    static let windowsLibraries = ["d3d10", "d3d11", "d3d12", "dxgi"]
    static let frameworkName = "D3DMetal.framework"
    static let sharedLibraryName = "libd3dshared.dylib"
    static let licenceName = "License.rtf"
    static let dlssFolder = "dlss"
    static let dlssLibraries = ["nvapi64": "nvapi64", "nvngx-on-metalfx": "nvngx"]

    public let folder: URL

    public init(folder: URL) {
        self.folder = folder
    }

    static var requiredRelativePaths: [String] {
        windowsLibraries.flatMap { ["\(wineFolder)/x86_64-windows/\($0).dll", "\(wineFolder)/x86_64-unix/\($0).so"] }
            + ["\(externalFolder)/\(sharedLibraryName)", "\(externalFolder)/\(frameworkName)"]
    }

    static var dlssRelativePaths: [String: String] {
        let files = dlssLibraries.flatMap { source, name in
            [
                ("x86_64-windows/\(source).dll", "x86_64-windows/\(name).dll"),
                ("x86_64-unix/\(source).so", "x86_64-unix/\(name).so"),
            ]
        }
        return Dictionary(
            uniqueKeysWithValues: files.map { ("\(wineFolder)/\($0.0)", "\(dlssFolder)/\($0.1)") })
    }

    public var isComplete: Bool {
        hasFiles(Self.requiredRelativePaths)
    }

    public var hasDLSS: Bool {
        hasFiles(Array(Self.dlssRelativePaths.values))
    }

    private func hasFiles(_ paths: [String]) -> Bool {
        paths.allSatisfy { FileManager.default.fileExists(atPath: folder.appending(path: $0).path) }
    }

    var sharedLibrary: URL {
        folder.appending(path: "\(Self.externalFolder)/\(Self.sharedLibraryName)")
    }

    var libraryPath: URL {
        folder.appending(path: Self.wineFolder, directoryHint: .isDirectory)
    }

    var dlssLibraryPath: URL {
        folder.appending(path: Self.dlssFolder, directoryHint: .isDirectory)
    }
}
