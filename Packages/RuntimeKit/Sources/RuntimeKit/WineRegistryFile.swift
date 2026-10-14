import Foundation

struct WineRegistryFile {
    static let folder = "drive_c/windows/temp"
    static let windowsFolder = #"C:\windows\temp"#
    static let header = ["REGEDIT4", ""]

    let name: String

    var windowsPath: String {
        #"\#(Self.windowsFolder)\\#(name)"#
    }

    func write(_ lines: [String], in prefix: URL) throws {
        let file = prefix.appending(path: "\(Self.folder)/\(name)")
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data((Self.header + lines).joined(separator: "\r\n").utf8).write(to: file, options: .atomic)
    }
}
