import Foundation
import Testing

@testable import LaunchKit

struct WindowsProgramNameTests {
    private static func version(_ name: String) -> [UInt8] {
        "ProductName\0\0\(name)\0More\0".utf16.flatMap { [UInt8($0 & 0xFF), UInt8($0 >> 8)] }
    }

    @Test(arguments: [
        ("krita-x64-5.3.5-setup", "Krita"), ("Notepad++ Installer", "Notepad++"), ("7-Zip 26.06 (x64)", "7-Zip"),
        ("VLC media player", "VLC media player"), ("setup", ""), ("Bad\u{0007}Name", "BadName"),
    ])
    func leavesInstallerWordsAndVersionsOut(text: String, expected: String) {
        #expect(WindowsProgramName.cleaned(text) == expected)
    }

    @Test func keepsTheFileNameWhenNothingElseIsLeft() {
        #expect(WindowsProgramName.suggested(for: URL(filePath: "/none/setup.exe")) == "setup")
    }

    @Test func readsTheProductName() {
        #expect(WindowsProgramName.productName(in: Self.version("Krita")) == "Krita")
    }

    @Test(arguments: [[UInt8](), [0x50], Array("ProductName".utf8), Array(version("").prefix(24))])
    func findsNoProductNameInDamagedDetails(bytes: [UInt8]) {
        #expect(WindowsProgramName.productName(in: bytes) == nil)
    }
}
