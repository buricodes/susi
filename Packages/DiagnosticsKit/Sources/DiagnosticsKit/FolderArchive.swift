import Foundation

public enum FolderArchive {
    public static func zip(_ folder: URL, to destination: URL) throws {
        var coordinationError: NSError?
        var copyError: (any Error)?
        let coordinator = NSFileCoordinator()
        coordinator.coordinate(readingItemAt: folder, options: .forUploading, error: &coordinationError) { archive in
            do {
                try replace(destination, with: archive)
            } catch {
                copyError = error
            }
        }
        if let failure = coordinationError ?? copyError {
            throw failure
        }
    }

    private static func replace(_ destination: URL, with archive: URL) throws {
        if FileManager.default.fileExists(atPath: destination.path) {
            try FileManager.default.removeItem(at: destination)
        }
        try FileManager.default.copyItem(at: archive, to: destination)
    }
}
