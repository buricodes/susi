import Foundation

enum WindowsProgramName {
    static let versionType: UInt32 = 16
    static let maximumLength = 60
    static let installerWords: Set<String> = ["setup", "install", "installer", "installation", "wizard"]
    static let platformWords: Set<String> = [
        "x64", "x86", "x32", "amd64", "win", "win32", "win64", "windows", "64bit", "32bit", "64", "32", "bit",
    ]

    static func suggested(for program: URL) -> String {
        let fileName = program.deletingPathExtension().lastPathComponent
        let candidates = [productName(of: program), fileName].compactMap { $0 }.map(cleaned)
        return candidates.first { !$0.isEmpty } ?? fileName
    }

    static func soundsLikeInstaller(_ fileName: String) -> Bool {
        let name = fileName.lowercased()
        return installerWords.contains { name.contains($0) }
    }

    static func cleaned(_ name: String) -> String {
        let printable = String(name.unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) })
        let separators = printable.contains(" ") ? "()[]" : "-_()[]"
        let words = printable.split { $0.isWhitespace || separators.contains($0) }.map(String.init)
        let kept = words.prefix { !isVersion($0) }.filter { word in
            let plain = word.lowercased()
            return !installerWords.contains(plain) && !platformWords.contains(plain)
        }
        let text = String(kept.joined(separator: " ").prefix(maximumLength))
        guard let first = text.first, first.isLowercase else {
            return text
        }
        return first.uppercased() + text.dropFirst()
    }

    static func productName(of program: URL) -> String? {
        PEFile.reading(program) { PEResources(file: $0)?.first(ofType: versionType) }.flatMap(productName(in:))
    }

    static func productName(in version: [UInt8]) -> String? {
        let key = Array("ProductName\0".utf16).flatMap { [UInt8($0 & 0xFF), UInt8($0 >> 8)] }
        guard let found = Data(version).range(of: Data(key)) else {
            return nil
        }
        var units: [UInt16] = []
        for start in stride(from: found.upperBound, to: version.count - 1, by: 2) {
            let unit = UInt16(version[start]) | UInt16(version[start + 1]) << 8
            if unit != 0 {
                units.append(unit)
            } else if !units.isEmpty {
                break
            }
        }
        let name = String(decoding: units, as: UTF16.self).trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : name
    }

    private static func isVersion(_ word: String) -> Bool {
        let number = word.first == "v" ? word.dropFirst() : Substring(word)
        return number.first?.isNumber == true && number.contains(".")
            && number.allSatisfy { $0.isNumber || $0 == "." }
    }
}
