import Foundation

public enum DLSSPrograms {
    static let libraryPrefix = "nvngx_dlss"

    public static func names(in gameFolder: URL) -> Set<String> {
        let enumerator = FileManager.default.enumerator(at: gameFolder, includingPropertiesForKeys: nil)
        let names = (enumerator?.allObjects as? [URL] ?? []).map(\.lastPathComponent)
        guard names.contains(where: { $0.lowercased().hasPrefix(libraryPrefix) }) else {
            return []
        }
        return Set(names.filter { $0.lowercased().hasSuffix(".exe") })
    }
}
