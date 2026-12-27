import Foundation

struct PEResources {
    static let directory = 2
    static let maximumEntries = 512
    static let maximumBytes = 1 << 20

    private struct Entry {
        let id: UInt32
        let target: UInt32
        let isDirectory: Bool
    }

    private let file: PEFile
    private let root: UInt64

    init?(file: PEFile) {
        guard let entry = file.directories[Self.directory], entry.address != 0,
            let root = file.fileOffset(of: entry.address)
        else {
            return nil
        }
        self.file = file
        self.root = root
    }

    func first(ofType type: UInt32, id: UInt32? = nil) -> [UInt8]? {
        guard let typeEntry = entries(at: 0).first(where: { $0.id == type && $0.isDirectory }),
            let named = entries(at: typeEntry.target)
                .first(where: { id == nil ? $0.isDirectory : $0.id == id && $0.isDirectory }),
            let language = entries(at: named.target).first(where: { !$0.isDirectory })
        else {
            return nil
        }
        let leaf = file.read(at: root + UInt64(language.target), count: 8)
        let size = Int(PEFile.value(leaf, at: 4, count: 4))
        guard leaf.count == 8, size > 0, size <= Self.maximumBytes,
            let offset = file.fileOffset(of: PEFile.value(leaf, at: 0, count: 4))
        else {
            return nil
        }
        let bytes = file.read(at: offset, count: size)
        return bytes.count == size ? bytes : nil
    }

    private func entries(at directory: UInt32) -> [Entry] {
        let header = file.read(at: root + UInt64(directory), count: 16)
        guard header.count == 16 else {
            return []
        }
        let count = min(
            Int(PEFile.value(header, at: 12, count: 2)) + Int(PEFile.value(header, at: 14, count: 2)),
            Self.maximumEntries)
        let table = file.read(at: root + UInt64(directory) + 16, count: count * 8)
        return stride(from: 0, to: table.count - 7, by: 8).map { start in
            let target = PEFile.value(table, at: start + 4, count: 4)
            return Entry(
                id: PEFile.value(table, at: start, count: 4), target: target & 0x7FFF_FFFF,
                isDirectory: target & 0x8000_0000 != 0)
        }
    }
}
