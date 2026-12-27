import Foundation
import Testing

@testable import RuntimeKit

final class WindowsFontsTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "RuntimeKitTests-\(UUID().uuidString)")
    private var source: URL { root.appending(path: "fonts") }
    private var windows: URL { root.appending(path: "prefix/drive_c/windows/Fonts") }

    init() throws {
        try FileManager.default.createDirectory(at: source, withIntermediateDirectories: true)
        for name in ["Arial.ttf", "Arial Bold.ttf", "Zapfino.ttf"] {
            try Data(name.utf8).write(to: source.appending(path: name))
        }
    }

    deinit {
        try? FileManager.default.removeItem(at: root)
    }

    @Test func linksOnlyTheUsualWindowsFontsThisMacHas() throws {
        try FileManager.default.createDirectory(
            at: windows.deletingLastPathComponent(), withIntermediateDirectories: true)
        try WindowsFonts.link(from: source, in: root.appending(path: "prefix"))

        #expect(
            try FileManager.default.contentsOfDirectory(atPath: windows.path).sorted() == [
                "Arial Bold.ttf", "Arial.ttf",
            ])
        #expect(
            try FileManager.default.destinationOfSymbolicLink(atPath: windows.appending(path: "Arial.ttf").path)
                == source.appending(path: "Arial.ttf").path)
    }

    @Test func keepsFontsAProgramInstalled() throws {
        try FileManager.default.createDirectory(at: windows, withIntermediateDirectories: true)
        try Data("own".utf8).write(to: windows.appending(path: "Arial.ttf"))

        try WindowsFonts.link(from: source, in: root.appending(path: "prefix"))
        try WindowsFonts.link(from: source, in: root.appending(path: "prefix"))

        #expect(try String(contentsOf: windows.appending(path: "Arial.ttf"), encoding: .utf8) == "own")
    }
}
