import Foundation

public enum PEIcon {
    static let iconType: UInt32 = 3
    static let groupIconType: UInt32 = 14
    static let maximumImages = 16
    static let groupHeaderBytes = 6
    static let groupEntryBytes = 14
    static let fileEntryBytes = 16

    public static func icoData(of executable: URL) -> Data? {
        PEFile.reading(executable) { file in
            guard let resources = PEResources(file: file), let group = resources.first(ofType: groupIconType) else {
                return nil
            }
            return ico(from: group, in: resources)
        }
    }

    private static func ico(from group: [UInt8], in resources: PEResources) -> Data? {
        let count = min(Int(PEFile.value(group, at: 4, count: 2)), maximumImages)
        var headers: [[UInt8]] = []
        var images: [[UInt8]] = []
        for index in 0..<count {
            let start = groupHeaderBytes + index * groupEntryBytes
            guard start + groupEntryBytes <= group.count else {
                break
            }
            let id = PEFile.value(group, at: start + 12, count: 2)
            guard let image = resources.first(ofType: iconType, id: id), !image.isEmpty else {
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

    private static func littleEndian(_ value: UInt32, _ count: Int) -> [UInt8] {
        (0..<count).map { UInt8(truncatingIfNeeded: value >> (8 * $0)) }
    }
}
