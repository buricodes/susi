import Foundation

enum PEImports {
    static let maximumDescriptors = 1024
    static let maximumNameBytes = 256
    static let importDirectory = 1
    static let delayImportDirectory = 13
    static let importDescriptorSize = 20
    static let importNameOffset = 12
    static let delayDescriptorSize = 32
    static let delayNameOffset = 4

    static func libraries(of executable: URL) -> Set<String> {
        PEFile.reading(executable) { file in
            names(in: file, directory: importDirectory, size: importDescriptorSize, nameOffset: importNameOffset)
                .union(
                    names(
                        in: file, directory: delayImportDirectory, size: delayDescriptorSize,
                        nameOffset: delayNameOffset))
        } ?? []
    }

    static func sectionNames(of executable: URL) -> [String] {
        PEFile.reading(executable) { $0.sections.map(\.name) } ?? []
    }

    private static func names(in file: PEFile, directory: Int, size: Int, nameOffset: Int) -> Set<String> {
        guard let entry = file.directories[directory], entry.address != 0,
            let start = file.fileOffset(of: entry.address)
        else {
            return []
        }
        var names: Set<String> = []
        for index in 0..<maximumDescriptors {
            let descriptor = file.read(at: start + UInt64(index * size), count: size)
            guard descriptor.count == size, descriptor.contains(where: { $0 != 0 }) else {
                break
            }
            let nameAddress = PEFile.value(descriptor, at: nameOffset, count: 4)
            if let offset = file.fileOffset(of: nameAddress), let name = cString(in: file, at: offset) {
                names.insert(name.lowercased())
            }
        }
        return names
    }

    private static func cString(in file: PEFile, at offset: UInt64) -> String? {
        let bytes = file.read(at: offset, count: maximumNameBytes)
        guard let end = bytes.firstIndex(of: 0), end > 0, bytes[..<end].allSatisfy({ $0 >= 0x20 && $0 < 0x7F }) else {
            return nil
        }
        return String(bytes: bytes[..<end], encoding: .ascii)
    }
}
