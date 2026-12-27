import Foundation
import RuntimeKit

extension AppModel {
    var importedD3DMetal: D3DMetalLibraries? {
        let libraries = D3DMetalLibraries(folder: environment.d3dmetalFolder)
        return libraries.isComplete ? libraries : nil
    }

    public var hasD3DMetal: Bool {
        importedD3DMetal != nil
    }

    public func importD3DMetal(from diskImage: URL) async {
        isImportingD3DMetal = true
        defer { isImportingD3DMetal = false }
        do {
            try FileManager.default.createDirectory(at: environment.supportFolder, withIntermediateDirectories: true)
            _ = try await D3DMetalImporter().importLibraries(from: diskImage, into: environment.d3dmetalFolder)
        } catch {
            report(error)
        }
    }
}
