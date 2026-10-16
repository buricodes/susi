import Foundation

public struct D3DMetalLibraries: Sendable, Equatable {
    static let wineFolder = "wine"
    static let externalFolder = "external"
    static let windowsLibraries = ["d3d10", "d3d11", "d3d12", "dxgi"]
    static let frameworkName = "D3DMetal.framework"
    static let sharedLibraryName = "libd3dshared.dylib"
    static let licenceName = "License.rtf"

    public let folder: URL

    public init(folder: URL) {
        self.folder = folder
    }

    static var requiredRelativePaths: [String] {
        windowsLibraries.flatMap { ["\(wineFolder)/x86_64-windows/\($0).dll", "\(wineFolder)/x86_64-unix/\($0).so"] }
            + ["\(externalFolder)/\(sharedLibraryName)", "\(externalFolder)/\(frameworkName)"]
    }

    public var isComplete: Bool {
        Self.requiredRelativePaths.allSatisfy {
            FileManager.default.fileExists(atPath: folder.appending(path: $0).path)
        }
    }

    var sharedLibrary: URL {
        folder.appending(path: "\(Self.externalFolder)/\(Self.sharedLibraryName)")
    }

    var libraryPath: URL {
        folder.appending(path: Self.wineFolder, directoryHint: .isDirectory)
    }
}
