import Foundation

public struct SteamAntiCheat: Sendable, Equatable {
    public let name: String
    public let needsSecureBoot: Bool

    public init(name: String, needsSecureBoot: Bool) {
        self.name = name
        self.needsSecureBoot = needsSecureBoot
    }

    private static let sectionStart = "class=\"anticheat_section"
    private static let kernelNotice = "Kernel Level Anti-Cheat"
    private static let secureBoot = "Secure Boot"
    private static let sectionLength = 2_000

    public static func pageAddress(appID: Int) -> URL? {
        guard appID > 0 else {
            return nil
        }
        var components = URLComponents()
        components.scheme = "https"
        components.host = SteamStorePage.host
        components.path = "/app/\(appID)/"
        components.queryItems = [URLQueryItem(name: "l", value: "english")]
        return components.url
    }

    public static func readKernelLevel(_ page: Data) -> SteamAntiCheat? {
        guard let html = String(bytes: page, encoding: .utf8), let start = html.firstRange(of: sectionStart)?.lowerBound
        else {
            return nil
        }
        let section = html[start...].prefix(sectionLength)
        guard section.contains(kernelNotice), let entry = section.firstMatch(of: /class="anticheat_name">([^<]+)</),
            let name = SteamGameDetails.plainText(String(entry.output.1).replacing(" Anti-Cheat", with: ""))
        else {
            return nil
        }
        return SteamAntiCheat(name: name, needsSecureBoot: section.contains(secureBoot))
    }
}
