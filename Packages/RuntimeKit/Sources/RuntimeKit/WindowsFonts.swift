import Foundation

enum WindowsFonts {
    static let macFolder = URL(filePath: "/System/Library/Fonts/Supplemental", directoryHint: .isDirectory)
    static let windowsFolder = "drive_c/windows"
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
        let folder = windows.appending(path: "Fonts", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let present = Set(try FileManager.default.contentsOfDirectory(atPath: folder.path))
        for name in fileNames where !present.contains(name) {
            let font = source.appending(path: name)
            if FileManager.default.fileExists(atPath: font.path) {
                try FileManager.default.createSymbolicLink(at: folder.appending(path: name), withDestinationURL: font)
            }
        }
    }

    private static var fileNames: [String] {
        families.flatMap { family in styles.map { "\(family)\($0).ttf" } }
    }
}
