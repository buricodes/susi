import Foundation

extension SteamAppInfo {
    enum Field: UInt8 {
        case section = 0
        case text = 1
        case int32 = 2
        case float = 3
        case pointer = 4
        case wideText = 5
        case colour = 6
        case uint64 = 7
        case end = 8
        case int64 = 10
        case alternateEnd = 11
    }

    indirect enum Value {
        case text(String)
        case section([String: Value])
        case number(Int64)
        case other

        var number: Int64? {
            switch self {
            case .number(let number): number
            case .text(let text): Int64(text)
            case .section, .other: nil
            }
        }

        var text: String? {
            guard case .text(let text) = self else {
                return nil
            }
            return text
        }

        var section: [String: Value]? {
            guard case .section(let section) = self else {
                return nil
            }
            return section
        }
    }

    struct Reader {
        let bytes: [UInt8]
        var position = 0
        var keys: [String]?

        init(bytes: [UInt8]) {
            self.bytes = bytes
        }

        static func keyTable(in bytes: [UInt8], at offset: UInt64) -> [String]? {
            guard offset < UInt64(bytes.count) else {
                return nil
            }
            var reader = Reader(bytes: bytes)
            reader.position = Int(offset)
            return reader.uint32().flatMap { reader.keyTable(count: $0) }
        }

        mutating func keyTable(count: UInt32) -> [String]? {
            guard Int(count) <= bytes.count else {
                return nil
            }
            var keys: [String] = []
            keys.reserveCapacity(Int(count))
            for _ in 0..<count {
                guard let key = cString() else {
                    return nil
                }
                keys.append(key)
            }
            return keys
        }

        mutating func section(depth: Int) -> [String: Value]? {
            guard depth < SteamAppInfo.maximumDepth else {
                return nil
            }
            var values: [String: Value] = [:]
            while let raw = byte() {
                guard let field = Field(rawValue: raw) else {
                    return nil
                }
                if field == .end || field == .alternateEnd {
                    return values
                }
                guard let key = key(), let value = value(of: field, depth: depth) else {
                    return nil
                }
                values[key.lowercased()] = value
            }
            return nil
        }

        private mutating func value(of field: Field, depth: Int) -> Value? {
            switch field {
            case .section: section(depth: depth + 1).map(Value.section)
            case .text: cString().map(Value.text)
            case .int32: uint32().map { .number(Int64(Int32(bitPattern: $0))) }
            case .float, .pointer, .colour: skip(4) ? .other : nil
            case .uint64, .int64: uint64().map { .number(Int64(bitPattern: $0)) }
            case .wideText: wideString() ? .other : nil
            case .end, .alternateEnd: nil
            }
        }

        private mutating func key() -> String? {
            guard let keys else {
                return cString()
            }
            guard let index = uint32(), Int(index) < keys.count else {
                return nil
            }
            return keys[Int(index)]
        }

        func offset(advancedBy count: Int) -> Int? {
            let end = position + count
            return end <= bytes.count ? end : nil
        }

        mutating func skip(_ count: Int) -> Bool {
            guard let end = offset(advancedBy: count) else {
                return false
            }
            position = end
            return true
        }

        mutating func byte() -> UInt8? {
            guard position < bytes.count else {
                return nil
            }
            defer { position += 1 }
            return bytes[position]
        }

        mutating func uint32() -> UInt32? {
            littleEndian(byteCount: 4).map(UInt32.init)
        }

        mutating func uint64() -> UInt64? {
            littleEndian(byteCount: 8)
        }

        private mutating func littleEndian(byteCount: Int) -> UInt64? {
            guard let end = offset(advancedBy: byteCount) else {
                return nil
            }
            let value = bytes[position..<end].reversed().reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
            position = end
            return value
        }

        mutating func cString() -> String? {
            guard let terminator = bytes[position...].firstIndex(of: 0) else {
                return nil
            }
            let text = String(bytes: bytes[position..<terminator], encoding: .utf8)
            position = terminator + 1
            return text
        }

        private mutating func wideString() -> Bool {
            while let low = byte(), let high = byte() {
                if low == 0, high == 0 {
                    return true
                }
            }
            return false
        }
    }
}
