import Foundation

struct PEFile {
    static let directoryCount = 16
    static let maximumSections = 96

    struct Section {
        let name: String
        let virtualAddress: UInt32
        let virtualSize: UInt32
        let rawOffset: UInt32
        let rawSize: UInt32
    }

    let handle: FileHandle
    let sections: [Section]
    let directories: [Int: (address: UInt32, size: UInt32)]

    static func reading<Result>(_ executable: URL, _ body: (PEFile) -> Result?) -> Result? {
        guard let handle = try? FileHandle(forReadingFrom: executable) else {
            return nil
        }
        defer { try? handle.close() }
        return PEFile(handle: handle).flatMap(body)
    }

    private init?(handle: FileHandle) {
        self.handle = handle
        let header = Self.read(handle, at: 0, count: WindowsExecutableInspector.headerBytes)
        guard let peOffset = WindowsExecutableInspector.peOffset(inHeader: header) else {
            return nil
        }
        let sectionCount = Int(Self.value(header, at: peOffset + 6, count: 2))
        let optionalSize = Int(Self.value(header, at: peOffset + 20, count: 2))
        let optional = peOffset + 24
        guard optional + 2 <= header.count else {
            return nil
        }
        let isWide = Self.value(header, at: optional, count: 2) == 0x20B
        let directoriesStart = optional + (isWide ? 112 : 96)
        var directories: [Int: (address: UInt32, size: UInt32)] = [:]
        for index in 0..<Self.directoryCount where directoriesStart + index * 8 + 8 <= header.count {
            let entry = directoriesStart + index * 8
            directories[index] = (Self.value(header, at: entry, count: 4), Self.value(header, at: entry + 4, count: 4))
        }
        self.directories = directories
        sections = (0..<min(sectionCount, Self.maximumSections)).compactMap { index -> Section? in
            let start = optional + optionalSize + index * 40
            guard start + 40 <= header.count else {
                return nil
            }
            let nameBytes = header[start..<start + 8].prefix { $0 != 0 }
            return Section(
                name: String(bytes: nameBytes, encoding: .ascii) ?? "",
                virtualAddress: Self.value(header, at: start + 12, count: 4),
                virtualSize: Self.value(header, at: start + 8, count: 4),
                rawOffset: Self.value(header, at: start + 20, count: 4),
                rawSize: Self.value(header, at: start + 16, count: 4))
        }
    }

    func fileOffset(of address: UInt32) -> UInt64? {
        sections.first { section in
            let length = max(section.virtualSize, section.rawSize)
            return address >= section.virtualAddress
                && UInt64(address) < UInt64(section.virtualAddress) + UInt64(length)
        }.map { UInt64($0.rawOffset) + UInt64(address - $0.virtualAddress) }
    }

    func read(at offset: UInt64, count: Int) -> [UInt8] {
        Self.read(handle, at: offset, count: count)
    }

    static func value(_ bytes: [UInt8], at offset: Int, count: Int) -> UInt32 {
        guard offset >= 0, offset + count <= bytes.count else {
            return 0
        }
        return bytes[offset..<offset + count].reversed().reduce(0) { $0 << 8 | UInt32($1) }
    }

    private static func read(_ handle: FileHandle, at offset: UInt64, count: Int) -> [UInt8] {
        guard count > 0, (try? handle.seek(toOffset: offset)) != nil else {
            return []
        }
        return [UInt8]((try? handle.read(upToCount: count)) ?? Data())
    }
}
