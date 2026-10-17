import Foundation

public enum PEIcon {
    static let resourceDirectory = 2
    static let iconType: UInt32 = 3
    static let groupIconType: UInt32 = 14
    static let maximumEntries = 512
    static let maximumImages = 16
    static let maximumImageBytes = 1 << 20
    static let groupHeaderBytes = 6
    static let groupEntryBytes = 14
    static let fileEntryBytes = 16

    private struct Entry {
        let id: UInt32
        let target: UInt32
        let isDirectory: Bool
    }

    public static func icoData(of executable: URL) -> Data? {
        PEFile.reading(executable) { file in
            guard let root = file.directories[resourceDirectory], root.address != 0,
                let rootOffset = file.fileOffset(of: root.address),
                let group = firstResource(ofType: groupIconType, id: nil, in: file, root: rootOffset)
            else {
                return nil
            }
            return ico(from: group, in: file, root: rootOffset)
        }
    }

    private static func ico(from group: [UInt8], in file: PEFile, root: UInt64) -> Data? {
        let count = min(Int(PEFile.value(group, at: 4, count: 2)), maximumImages)
        var headers: [[UInt8]] = []
        var images: [[UInt8]] = []
        for index in 0..<count {
            let start = groupHeaderBytes + index * groupEntryBytes
            guard start + groupEntryBytes <= group.count else {
                break
            }
            let id = PEFile.value(group, at: start + 12, count: 2)
            guard let image = firstResource(ofType: iconType, id: id, in: file, root: root), !image.isEmpty else {
                continue
            }
            headers.append(Array(group[start..<start + 8]))
            images.append(image)
        }
        guard !images.isEmpty else {
            return nil
        }
        var data = Data(littleEndian(0, 2) + littleEndian(1, 2) + littleEndian(UInt32(images.count), 2))
        var offset = UInt32(groupHeaderBytes + images.count * fileEntryBytes)
        for (header, image) in zip(headers, images) {
            data.append(contentsOf: header + littleEndian(UInt32(image.count), 4) + littleEndian(offset, 4))
            offset += UInt32(image.count)
        }
        for image in images {
            data.append(contentsOf: image)
        }
        return data
    }

    private static func firstResource(ofType type: UInt32, id: UInt32?, in file: PEFile, root: UInt64) -> [UInt8]? {
        guard let typeEntry = entries(at: 0, in: file, root: root).first(where: { $0.id == type && $0.isDirectory }),
            let named = entries(at: typeEntry.target, in: file, root: root)
                .first(where: { id == nil ? $0.isDirectory : $0.id == id && $0.isDirectory }),
            let language = entries(at: named.target, in: file, root: root).first(where: { !$0.isDirectory })
        else {
            return nil
        }
        let leaf = file.read(at: root + UInt64(language.target), count: 8)
        let size = Int(PEFile.value(leaf, at: 4, count: 4))
        guard leaf.count == 8, size > 0, size <= maximumImageBytes,
            let offset = file.fileOffset(of: PEFile.value(leaf, at: 0, count: 4))
        else {
            return nil
        }
        let bytes = file.read(at: offset, count: size)
        return bytes.count == size ? bytes : nil
    }

    private static func entries(at directory: UInt32, in file: PEFile, root: UInt64) -> [Entry] {
        let header = file.read(at: root + UInt64(directory), count: 16)
        guard header.count == 16 else {
            return []
        }
        let count = min(
            Int(PEFile.value(header, at: 12, count: 2)) + Int(PEFile.value(header, at: 14, count: 2)), maximumEntries)
        let table = file.read(at: root + UInt64(directory) + 16, count: count * 8)
        return stride(from: 0, to: table.count - 7, by: 8).map { start in
            let target = PEFile.value(table, at: start + 4, count: 4)
            return Entry(
                id: PEFile.value(table, at: start, count: 4), target: target & 0x7FFF_FFFF,
                isDirectory: target & 0x8000_0000 != 0)
        }
    }

    private static func littleEndian(_ value: UInt32, _ count: Int) -> [UInt8] {
        (0..<count).map { UInt8(truncatingIfNeeded: value >> (8 * $0)) }
    }
}
