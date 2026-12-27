import Foundation
import Testing

@testable import LaunchKit

struct AppInfoBuilder {
    struct App {
        let appID: UInt32
        let type: String
        let name: String
        var developer: String?
        var releaseDate: UInt32?
        var reviewScore: UInt32?
        var categories: [Int] = []
    }

    var usesKeyTable = true

    func data(_ apps: [App]) -> Data {
        var keys: [String] = []
        var body: [UInt8] = []
        for app in apps {
            let tree = tree(of: app, keys: &keys)
            body += uint32(app.appID) + uint32(UInt32(SteamAppInfo.entryHeaderBytes + tree.count))
            body += [UInt8](repeating: 0, count: SteamAppInfo.entryHeaderBytes) + tree
        }
        body += uint32(0)
        let magic = usesKeyTable ? SteamAppInfo.tableKeysMagic : SteamAppInfo.inlineKeysMagic
        var header = uint32(magic) + uint32(1)
        guard usesKeyTable else {
            return Data(header + body)
        }
        let tableOffset = UInt64(header.count + 8 + body.count)
        header += (0..<8).map { UInt8(truncatingIfNeeded: tableOffset >> ($0 * 8)) }
        let table = uint32(UInt32(keys.count)) + keys.flatMap { Array($0.utf8) + [0] }
        return Data(header + body + table)
    }

    func splitFile(_ apps: [App]) -> Data {
        var keys: [String] = []
        var index: [UInt8] = []
        var body: [UInt8] = []
        for (position, app) in apps.enumerated() {
            let record = [UInt8](repeating: 0xAB, count: SteamAppInfo.checksumBytes) + tree(of: app, keys: &keys)
            let detailBytes = 64 + position * 4
            index += uint32(app.appID) + uint32(UInt32(body.count)) + uint32(UInt32(record.count))
            index += uint32(UInt32(detailBytes)) + [UInt8](repeating: 0, count: detailBytes)
            body += record
        }
        var table: [UInt8] = []
        for key in keys {
            table += Array(key.utf8) + [0]
        }
        let counts = [256, apps.count, index.count, keys.count, table.count, body.count, 0, 0].map(UInt32.init)
        let header: [UInt32] = [SteamAppInfo.splitFileMagic, SteamAppInfo.splitFileVersion, 0] + counts
        var file = header.flatMap(uint32)
        file += index
        file += table
        file += body
        return Data(file)
    }

    private func tree(of app: App, keys: inout [String]) -> [UInt8] {
        var tree: [UInt8] = []
        tree += section("appinfo", keys: &keys)
        tree += section("common", keys: &keys)
        tree += text("name", app.name, keys: &keys)
        tree += [2] + key("gameid", keys: &keys) + uint32(app.appID)
        tree += text("type", app.type, keys: &keys)
        if let developer = app.developer {
            tree += section("associations", keys: &keys) + section("0", keys: &keys)
            tree += text("type", "developer", keys: &keys) + text("name", developer, keys: &keys) + [8, 8]
        }
        if let releaseDate = app.releaseDate {
            tree += [2] + key("steam_release_date", keys: &keys) + uint32(releaseDate)
        }
        if let reviewScore = app.reviewScore {
            tree += [2] + key("review_score", keys: &keys) + uint32(reviewScore)
        }
        if !app.categories.isEmpty {
            tree += section("category", keys: &keys)
            for category in app.categories {
                tree += [2] + key("category_\(category)", keys: &keys) + uint32(1)
            }
            tree += [8]
        }
        tree += [8, 8, 8]
        return tree
    }

    private func section(_ name: String, keys: inout [String]) -> [UInt8] {
        [0] + key(name, keys: &keys)
    }

    private func text(_ name: String, _ value: String, keys: inout [String]) -> [UInt8] {
        [1] + key(name, keys: &keys) + Array(value.utf8) + [0]
    }

    private func key(_ name: String, keys: inout [String]) -> [UInt8] {
        guard usesKeyTable else {
            return Array(name.utf8) + [0]
        }
        if let index = keys.firstIndex(of: name) {
            return uint32(UInt32(index))
        }
        keys.append(name)
        return uint32(UInt32(keys.count - 1))
    }

    private func uint32(_ value: UInt32) -> [UInt8] {
        (0..<4).map { UInt8(truncatingIfNeeded: value >> ($0 * 8)) }
    }
}

struct SteamAppInfoTests {
    private let apps = [
        AppInfoBuilder.App(appID: 1_174_180, type: "Game", name: "Red Dead Redemption 2"),
        AppInfoBuilder.App(appID: 228_980, type: "Tool", name: "Steamworks Common Redistributables"),
    ]

    @Test func readsNamesAndTypesWithAKeyTable() throws {
        let info = try #require(SteamAppInfo.parse(AppInfoBuilder().data(apps)))

        #expect(info.apps[1_174_180] == SteamAppInfo.App(type: "Game", name: "Red Dead Redemption 2"))
        #expect(info.apps[228_980]?.type == "Tool")
    }

    @Test func readsTheOlderFormatWithInlineKeys() throws {
        let info = try #require(SteamAppInfo.parse(AppInfoBuilder(usesKeyTable: false).data(apps)))

        #expect(info.apps[1_174_180]?.name == "Red Dead Redemption 2")
    }

    @Test func readsStoreFacts() throws {
        let app = AppInfoBuilder.App(
            appID: 1_174_180, type: "Game", name: "Red Dead Redemption 2", developer: "Rockstar Games",
            releaseDate: 1_575_565_200, reviewScore: 8, categories: [2, 38, 22])

        let facts = try #require(SteamAppInfo.parse(AppInfoBuilder().data([app]))?.apps[1_174_180]?.facts)

        #expect(facts.developers == ["Rockstar Games"])
        #expect(facts.releaseDate == Date(timeIntervalSince1970: 1_575_565_200))
        #expect(facts.reviewSummary == "Very Positive")
        #expect(facts.features == ["Single-player", "Online co-op", "Steam achievements"])
        #expect(facts.metacriticScore == nil)
    }

    @Test func readsSteamsSplitFiles() throws {
        let info = try #require(SteamAppInfo.parse(AppInfoBuilder().splitFile(apps)))

        #expect(info.apps[1_174_180]?.name == "Red Dead Redemption 2")
        #expect(info.apps[228_980]?.type == "Tool")
    }

    @Test func readsAnEmptySplitFile() {
        #expect(SteamAppInfo.parse(AppInfoBuilder().splitFile([]))?.apps.isEmpty == true)
    }

    @Test func refusesSplitFilesCutShortAnywhere() {
        let whole = AppInfoBuilder().splitFile(apps)

        #expect((0..<whole.count).allSatisfy { SteamAppInfo.parse(whole.prefix($0)) == nil })
    }

    @Test func refusesUnknownOrCutShortFiles() {
        let whole = AppInfoBuilder().data(apps)

        #expect(SteamAppInfo.parse(Data([1, 2, 3, 4, 5, 6, 7, 8])) == nil)
        #expect(SteamAppInfo.parse(whole.prefix(40)) == nil)
    }
}
