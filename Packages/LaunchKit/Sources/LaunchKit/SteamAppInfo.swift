import Foundation

struct SteamAppInfo {
    struct App: Equatable {
        let type: String
        let name: String
        var facts = SteamStoreFacts()
    }

    static let maximumFileBytes = 256 * 1_048_576
    static let relativePath = "appcache/appinfo.vdf"
    static let inlineKeysMagic: UInt32 = 0x0756_4428
    static let tableKeysMagic: UInt32 = 0x0756_4429
    static let entryHeaderBytes = 60
    static let maximumDepth = 32

    private enum Field: UInt8 {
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

    let apps: [Int: App]

    static func load(from file: URL) -> SteamAppInfo? {
        guard let size = (try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize, size <= maximumFileBytes,
            let data = try? Data(contentsOf: file)
        else {
            return nil
        }
        return parse(data)
    }

    static func parse(_ data: Data) -> SteamAppInfo? {
        var reader = Reader(bytes: [UInt8](data))
        guard let magic = reader.uint32(), magic == inlineKeysMagic || magic == tableKeysMagic,
            reader.uint32() != nil
        else {
            return nil
        }
        if magic == tableKeysMagic {
            guard let tableOffset = reader.uint64(), let keys = Reader.keyTable(in: reader.bytes, at: tableOffset)
            else {
                return nil
            }
            reader.keys = keys
        }
        var apps: [Int: App] = [:]
        while let appID = reader.uint32(), appID != 0 {
            guard let size = reader.uint32(), let end = reader.offset(advancedBy: Int(size)),
                reader.skip(entryHeaderBytes)
            else {
                return nil
            }
            if let common = reader.section(depth: 0)?["appinfo"]?.section?["common"]?.section,
                let type = common["type"]?.text, let name = common["name"]?.text
            {
                apps[Int(appID)] = App(type: type, name: name, facts: facts(from: common))
            }
            reader.position = end
        }
        return SteamAppInfo(apps: apps)
    }

    private static func facts(from common: [String: Value]) -> SteamStoreFacts {
        var facts = SteamStoreFacts()
        for association in (common["associations"]?.section ?? [:]).sorted(by: { $0.key < $1.key }) {
            guard let fields = association.value.section, let name = fields["name"]?.text, !name.isEmpty else {
                continue
            }
            switch fields["type"]?.text {
            case "developer": facts.developers.append(name)
            case "publisher": facts.publishers.append(name)
            case "franchise": facts.franchises.append(name)
            default: break
            }
        }
        facts.releaseDate = (common["steam_release_date"] ?? common["original_release_date"])?.number
            .flatMap { $0 > 0 ? Date(timeIntervalSince1970: TimeInterval($0)) : nil }
        facts.metacriticScore = common["metacritic_score"]?.number.flatMap { (1...100).contains($0) ? Int($0) : nil }
        facts.reviewPercentage = common["review_percentage"]?.number.flatMap {
            (1...100).contains($0) ? Int($0) : nil
        }
        facts.reviewSummary = common["review_score"]?.number.flatMap { SteamStoreFacts.reviewSummaries[Int($0)] }
        facts.controllerSupport = common["controller_support"]?.text.flatMap {
            SteamStoreFacts.controllerDescriptions[$0]
        }
        let genreIDs = (common["genres"]?.section ?? [:]).sorted { $0.key < $1.key }.compactMap { $0.value.number }
        facts.genres = genreIDs.compactMap { SteamStoreFacts.genreNames[Int($0)] }
        let categories = Set((common["category"]?.section ?? [:]).keys)
        facts.features = SteamStoreFacts.featureNames.filter { categories.contains("category_\($0.0)") }.map(\.1)
        facts.languageCount = common["languages"]?.section?.count ?? 0
        return facts
    }

    private indirect enum Value {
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

    private struct Reader {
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
            guard let count = reader.uint32(), Int(count) <= bytes.count else {
                return nil
            }
            var keys: [String] = []
            keys.reserveCapacity(Int(count))
            for _ in 0..<count {
                guard let key = reader.cString() else {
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
