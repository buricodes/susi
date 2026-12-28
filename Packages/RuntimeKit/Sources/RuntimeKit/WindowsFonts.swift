import Foundation

enum WindowsFonts {
    static let macFolder = URL(filePath: "/System/Library/Fonts/Supplemental", directoryHint: .isDirectory)
    static let windowsFolder = "drive_c/windows"
    static let installedFontKeys = [
        #"HKEY_LOCAL_MACHINE\Software\Microsoft\Windows NT\CurrentVersion\Fonts"#,
        #"HKEY_LOCAL_MACHINE\Software\Microsoft\Windows\CurrentVersion\Fonts"#,
    ]
    static let externalFontKey = #"HKEY_CURRENT_USER\Software\Wine\Fonts\External Fonts"#
    static let families = [
        "Arial", "Comic Sans MS", "Courier New", "Georgia", "Impact", "Tahoma", "Times New Roman", "Trebuchet MS",
        "Verdana", "Webdings", "Wingdings",
    ]
    private static let styles = ["", " Bold", " Italic", " Bold Italic"]

    static func link(from source: URL = macFolder, in prefix: URL) throws {
        let windows = prefix.appending(path: windowsFolder, directoryHint: .isDirectory)
        guard FileManager.default.fileExists(atPath: windows.path) else {
            return
        }
        let folder = fontsFolder(in: prefix)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let present = Set(try FileManager.default.contentsOfDirectory(atPath: folder.path))
        for name in fileNames where !present.contains(name) {
            let font = source.appending(path: name)
            if FileManager.default.fileExists(atPath: font.path) {
                try FileManager.default.createSymbolicLink(at: folder.appending(path: name), withDestinationURL: font)
            }
        }
    }

    static func registration(in prefix: URL) -> [String] {
        let present = Set((try? FileManager.default.contentsOfDirectory(atPath: fontsFolder(in: prefix).path)) ?? [])
        let installed = fileNames.filter(present.contains)
        guard !installed.isEmpty else {
            return []
        }
        let values = installed.map { "\(registryName(of: $0))=\"\($0)\"" }
        return installedFontKeys.flatMap { ["[\($0)]"] + values + [""] }
            + ["[\(externalFontKey)]"] + installed.map { "\(registryName(of: $0))=-" } + [""]
    }

    private static func registryName(of file: String) -> String {
        "\"\(file.replacingOccurrences(of: ".ttf", with: "")) (TrueType)\""
    }

    private static func fontsFolder(in prefix: URL) -> URL {
        prefix.appending(path: "\(windowsFolder)/Fonts", directoryHint: .isDirectory)
    }

    private static var fileNames: [String] {
        families.flatMap { family in styles.map { "\(family)\($0).ttf" } }
    }
}
