import Foundation

public struct DownloadedProgram: Sendable, Equatable, Identifiable {
    public let file: URL
    public let name: String
    public let bytes: Int
    public let addedAt: Date

    public var id: URL {
        file
    }
}

public enum DownloadedPrograms {
    public static let limit = 5
    static let fileExtensions: Set<String> = ["exe", WindowsInstallerPackage.fileExtension]

    public static func isProgram(_ file: URL) -> Bool {
        fileExtensions.contains(file.pathExtension.lowercased())
    }

    public static func newest(in folder: URL) throws -> [DownloadedProgram] {
        let keys: Set<URLResourceKey> = [.fileSizeKey, .addedToDirectoryDateKey, .creationDateKey, .isRegularFileKey]
        let files = try FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: Array(keys), options: .skipsHiddenFiles)
        let programs = try files.filter(isProgram).map { ($0, try $0.resourceValues(forKeys: keys)) }
            .filter { $1.isRegularFile == true }
        return programs.sorted { addedAt($0.1) > addedAt($1.1) }.prefix(limit).map { file, values in
            DownloadedProgram(
                file: file, name: WindowsProgramName.suggested(for: file), bytes: values.fileSize ?? 0,
                addedAt: addedAt(values))
        }
    }

    private static func addedAt(_ values: URLResourceValues) -> Date {
        values.addedToDirectoryDate ?? values.creationDate ?? .distantPast
    }
}
