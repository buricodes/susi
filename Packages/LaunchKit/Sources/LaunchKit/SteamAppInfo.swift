import Foundation

struct SteamAppInfo {
    struct App: Equatable {
        let type: String
        let name: String
        var facts = SteamStoreFacts()
    }

    static let maximumFileBytes = 256 * 1_048_576
    static let singleFileRelativePath = "appcache/appinfo.vdf"
    static let splitFolderRelativePath = "appcache/appinfo"
    static let splitFileExtension = "vdf"
    static let inlineKeysMagic: UInt32 = 0x0756_4428
    static let tableKeysMagic: UInt32 = 0x0756_4429
    static let splitFileMagic: UInt32 = 0x0756_442A
    static let splitFileVersion: UInt32 = 1
    static let entryHeaderBytes = 60
    static let checksumBytes = 20
    static let maximumDepth = 32

    let apps: [Int: App]

    static func load(fromClient client: URL) -> SteamAppInfo? {
        let folder = client.appending(path: splitFolderRelativePath, directoryHint: .isDirectory)
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        let parts = files.filter { $0.pathExtension == splitFileExtension }.compactMap(load(from:))
        guard !parts.isEmpty else {
            return load(from: client.appending(path: singleFileRelativePath))
        }
        return SteamAppInfo(apps: parts.reduce(into: [:]) { $0.merge($1.apps) { _, new in new } })
    }

    private static func load(from file: URL) -> SteamAppInfo? {
        guard let size = (try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize, size <= maximumFileBytes,
            let data = try? Data(contentsOf: file)
        else {
            return nil
        }
        return parse(data)
    }

    static func parse(_ data: Data) -> SteamAppInfo? {
        var reader = Reader(bytes: [UInt8](data))
        switch reader.uint32() {
        case inlineKeysMagic: return parseSingleFile(&reader, hasKeyTable: false)
        case tableKeysMagic: return parseSingleFile(&reader, hasKeyTable: true)
        case splitFileMagic: return parseSplitFile(&reader)
        default: return nil
        }
    }

    private static func parseSingleFile(_ reader: inout Reader, hasKeyTable: Bool) -> SteamAppInfo? {
        guard reader.uint32() != nil else {
            return nil
        }
        if hasKeyTable {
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
            apps[Int(appID)] = app(from: &reader)
            reader.position = end
        }
        return SteamAppInfo(apps: apps)
    }

    private struct SplitEntry {
        let appID: Int
        let offset: Int
        let size: Int
    }

    private static func parseSplitFile(_ reader: inout Reader) -> SteamAppInfo? {
        guard reader.uint32() == splitFileVersion, reader.uint32() != nil, reader.uint32() != nil,
            let entryCount = reader.uint32(), let indexBytes = reader.uint32(), let keyCount = reader.uint32(),
            let keyBytes = reader.uint32(), let dataBytes = reader.uint32(), reader.uint32() != nil,
            reader.uint32() != nil, let keysStart = reader.offset(advancedBy: Int(indexBytes)),
            let entries = splitEntries(&reader, count: entryCount, end: keysStart)
        else {
            return nil
        }
        reader.position = keysStart
        guard let dataStart = reader.offset(advancedBy: Int(keyBytes)), let keys = reader.keyTable(count: keyCount),
            reader.position <= dataStart, dataStart + Int(dataBytes) <= reader.bytes.count
        else {
            return nil
        }
        reader.keys = keys
        var apps: [Int: App] = [:]
        for entry in entries where entry.size >= checksumBytes && entry.offset + entry.size <= Int(dataBytes) {
            reader.position = dataStart + entry.offset + checksumBytes
            apps[entry.appID] = app(from: &reader)
        }
        return SteamAppInfo(apps: apps)
    }

    private static func splitEntries(_ reader: inout Reader, count: UInt32, end: Int) -> [SplitEntry]? {
        var entries: [SplitEntry] = []
        for _ in 0..<count {
            guard let appID = reader.uint32(), let offset = reader.uint32(), let size = reader.uint32(),
                let detailBytes = reader.uint32(), reader.skip(Int(detailBytes)), reader.position <= end
            else {
                return nil
            }
            entries.append(SplitEntry(appID: Int(appID), offset: Int(offset), size: Int(size)))
        }
        return entries
    }

    private static func app(from reader: inout Reader) -> App? {
        guard let common = reader.section(depth: 0)?["appinfo"]?.section?["common"]?.section,
            let type = common["type"]?.text, let name = common["name"]?.text
        else {
            return nil
        }
        return App(type: type, name: name, facts: facts(from: common))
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
}
