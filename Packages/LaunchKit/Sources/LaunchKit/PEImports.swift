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

    private struct Section {
        let name: String
        let virtualAddress: UInt32
        let virtualSize: UInt32
        let rawOffset: UInt32
        let rawSize: UInt32
    }

    private struct Image {
        let handle: FileHandle
        let sections: [Section]
        let directories: [Int: (address: UInt32, size: UInt32)]
    }

    static func libraries(of executable: URL) -> Set<String> {
        guard let handle = try? FileHandle(forReadingFrom: executable) else {
            return []
        }
        defer { try? handle.close() }
        guard let image = image(handle) else {
            return []
        }
        return names(in: image, directory: importDirectory, size: importDescriptorSize, nameOffset: importNameOffset)
            .union(
                names(
                    in: image, directory: delayImportDirectory, size: delayDescriptorSize, nameOffset: delayNameOffset))
    }

    static func sectionNames(of executable: URL) -> [String] {
        guard let handle = try? FileHandle(forReadingFrom: executable) else {
            return []
        }
        defer { try? handle.close() }
        return image(handle)?.sections.map(\.name) ?? []
    }

    private static func image(_ handle: FileHandle) -> Image? {
        let header = read(handle, at: 0, count: WindowsExecutableInspector.headerBytes)
        guard let peOffset = WindowsExecutableInspector.peOffset(inHeader: header) else {
            return nil
        }
        let sectionCount = Int(value(header, at: peOffset + 6, count: 2))
        let optionalSize = Int(value(header, at: peOffset + 20, count: 2))
        let optional = peOffset + 24
        guard optional + 2 <= header.count else {
            return nil
        }
        let isWide = value(header, at: optional, count: 2) == 0x20B
        let directoriesStart = optional + (isWide ? 112 : 96)
        var directories: [Int: (address: UInt32, size: UInt32)] = [:]
        for index in [importDirectory, delayImportDirectory] where directoriesStart + index * 8 + 8 <= header.count {
            let entry = directoriesStart + index * 8
            directories[index] = (value(header, at: entry, count: 4), value(header, at: entry + 4, count: 4))
        }
        let sections = (0..<min(sectionCount, 96)).compactMap { index -> Section? in
            let start = optional + optionalSize + index * 40
            guard start + 40 <= header.count else {
                return nil
            }
            let nameBytes = header[start..<start + 8].prefix { $0 != 0 }
            return Section(
                name: String(bytes: nameBytes, encoding: .ascii) ?? "",
                virtualAddress: value(header, at: start + 12, count: 4),
                virtualSize: value(header, at: start + 8, count: 4),
                rawOffset: value(header, at: start + 20, count: 4), rawSize: value(header, at: start + 16, count: 4))
        }
        return Image(handle: handle, sections: sections, directories: directories)
    }

    private static func names(in image: Image, directory: Int, size: Int, nameOffset: Int) -> Set<String> {
        guard let entry = image.directories[directory], entry.address != 0,
            let start = fileOffset(of: entry.address, in: image.sections)
        else {
            return []
        }
        var names: Set<String> = []
        for index in 0..<maximumDescriptors {
            let descriptor = read(image.handle, at: start + UInt64(index * size), count: size)
            guard descriptor.count == size, descriptor.contains(where: { $0 != 0 }) else {
                break
            }
            let nameAddress = value(descriptor, at: nameOffset, count: 4)
            if let offset = fileOffset(of: nameAddress, in: image.sections),
                let name = cString(image.handle, at: offset)
            {
                names.insert(name.lowercased())
            }
        }
        return names
    }

    private static func fileOffset(of address: UInt32, in sections: [Section]) -> UInt64? {
        sections.first { section in
            let length = max(section.virtualSize, section.rawSize)
            return address >= section.virtualAddress
                && UInt64(address) < UInt64(section.virtualAddress) + UInt64(length)
        }.map { UInt64($0.rawOffset) + UInt64(address - $0.virtualAddress) }
    }

    private static func cString(_ handle: FileHandle, at offset: UInt64) -> String? {
        let bytes = read(handle, at: offset, count: maximumNameBytes)
        guard let end = bytes.firstIndex(of: 0), end > 0,
            bytes[..<end].allSatisfy({ $0 >= 0x20 && $0 < 0x7F })
        else {
            return nil
        }
        return String(bytes: bytes[..<end], encoding: .ascii)
    }

    private static func read(_ handle: FileHandle, at offset: UInt64, count: Int) -> [UInt8] {
        guard (try? handle.seek(toOffset: offset)) != nil else {
            return []
        }
        return [UInt8]((try? handle.read(upToCount: count)) ?? Data())
    }

    private static func value(_ bytes: [UInt8], at offset: Int, count: Int) -> UInt32 {
        guard offset >= 0, offset + count <= bytes.count else {
            return 0
        }
        return bytes[offset..<offset + count].reversed().reduce(0) { $0 << 8 | UInt32($1) }
    }
}
