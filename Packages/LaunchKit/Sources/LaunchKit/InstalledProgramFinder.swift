import Foundation

public enum InstalledProgramFinder {
    static let searchFolders = ["drive_c/Program Files", "drive_c/Program Files (x86)"]
    static let usersFolder = "drive_c/users"
    static let personalProgramsFolder = "AppData/Local"
    static let temporaryFolder = "Temp"
    static let helperPrefixes = [
        "unins", "uninst", "setup", "install", "vcredist", "vc_redist", "dxsetup", "dotnet", "unitycrashhandler",
        "crashreport", "crashpad", "update.exe", "squirrel.exe", "elevate.exe",
    ]

    public static func executables(under folder: URL) -> [URL] {
        let enumerator = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)
        return (enumerator?.allObjects as? [URL] ?? []).filter { $0.pathExtension.lowercased() == "exe" }
    }

    static func programs(in wineprefix: URL) -> Set<URL> {
        let shared = searchFolders.map { wineprefix.appending(path: $0) }
        return Set((shared + personalFolders(in: wineprefix)).flatMap(executables).map(\.standardizedFileURL))
    }

    private static func personalFolders(in wineprefix: URL) -> [URL] {
        subfolders(of: wineprefix.appending(path: usersFolder))
            .flatMap { subfolders(of: $0.appending(path: personalProgramsFolder)) }
            .filter { $0.lastPathComponent.caseInsensitiveCompare(temporaryFolder) != .orderedSame }
    }

    private static func subfolders(of folder: URL) -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [])
            .filter(\.hasDirectoryPath)
    }

    static func candidates(in wineprefix: URL, excluding existing: Set<URL>) -> [URL] {
        gamePrograms(programs(in: wineprefix).subtracting(existing))
    }

    static func mainProgram(in folder: URL) -> URL? {
        gamePrograms(executables(under: folder).map(\.standardizedFileURL)).first
    }

    private static func gamePrograms(_ programs: some Sequence<URL>) -> [URL] {
        programs.filter(isGameProgram)
            .sorted { (rank($0), $0.pathComponents.count, $0.path) < (rank($1), $1.pathComponents.count, $1.path) }
    }

    private static func rank(_ program: URL) -> Int {
        program.lastPathComponent.lowercased().hasSuffix(GameInspector.unrealProgramSuffix) ? 0 : 1
    }

    private static func isGameProgram(_ url: URL) -> Bool {
        let name = url.lastPathComponent.lowercased()
        return !helperPrefixes.contains { name.hasPrefix($0) }
    }
}
