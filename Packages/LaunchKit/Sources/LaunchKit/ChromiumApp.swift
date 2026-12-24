import CoreModels
import Foundation

public enum ChromiumApp {
    static let files = ["icudtl.dat", "resources.pak"]
    static let versionFolderPrefix = "app-"
    static let sharedGraphicsOption = "--in-process-gpu"

    public static func isChromiumApp(_ program: URL) -> Bool {
        let folder = program.deletingLastPathComponent()
        let siblings = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        let versions = siblings.filter {
            $0.hasDirectoryPath && $0.lastPathComponent.lowercased().hasPrefix(versionFolderPrefix)
        }
        return ([folder] + versions).contains { candidate in
            files.allSatisfy { FileManager.default.fileExists(atPath: candidate.appending(path: $0).path) }
        }
    }

    public static func launchArguments(_ arguments: [String], backend: GraphicsBackend) -> [String] {
        backend == .dxmt && !arguments.contains(sharedGraphicsOption) ? arguments + [sharedGraphicsOption] : arguments
    }
}
