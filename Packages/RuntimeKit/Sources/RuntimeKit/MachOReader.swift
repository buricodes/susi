import Foundation

public enum RuntimeArchitecture: String, CaseIterable, Codable, Sendable {
    case intel = "x86_64"
    case appleSilicon = "arm64"
}

enum MachOReader {
    private static let thin64Magic: UInt32 = 0xFEED_FACF
    private static let fatMagic: UInt32 = 0xCAFE_BABE
    private static let fat64Magic: UInt32 = 0xCAFE_BABF
    private static let cpuTypes: [UInt32: RuntimeArchitecture] = [0x0100_0007: .intel, 0x0100_000C: .appleSilicon]
    private static let headerBytes = 4096

    static func architectures(of url: URL) throws -> Set<RuntimeArchitecture> {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        return architectures(inHeader: try handle.read(upToCount: headerBytes) ?? Data())
    }

    static func architectures(inHeader data: Data) -> Set<RuntimeArchitecture> {
        let bytes = [UInt8](data)
        guard bytes.count >= 8 else {
            return []
        }
        if word(bytes, at: 0, bigEndian: false) == thin64Magic {
            return Set([cpuTypes[word(bytes, at: 4, bigEndian: false)]].compactMap { $0 })
        }
        let magic = word(bytes, at: 0, bigEndian: true)
        guard magic == fatMagic || magic == fat64Magic else {
            return []
        }
        let entrySize = magic == fatMagic ? 20 : 32
        let count = Int(word(bytes, at: 4, bigEndian: true))
        let offsets = (0..<count).map { 8 + $0 * entrySize }.filter { $0 + 4 <= bytes.count }
        return Set(offsets.compactMap { cpuTypes[word(bytes, at: $0, bigEndian: true)] })
    }

    private static func word(_ bytes: [UInt8], at offset: Int, bigEndian: Bool) -> UInt32 {
        let slice = bytes[offset..<offset + 4]
        let ordered = bigEndian ? Array(slice) : slice.reversed()
        return ordered.reduce(0) { $0 << 8 | UInt32($1) }
    }
}
