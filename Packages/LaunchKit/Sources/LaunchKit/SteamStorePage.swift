import Foundation

public struct SteamStorePage: Sendable, Equatable {
    public let summary: String?
    public let genres: [String]
    public let screenshots: [URL]

    public static let host = "store.steampowered.com"
    static let screenshotLimit = 6
    static let genreLimit = 3

    private struct Reply: Decodable {
        let data: Page?
    }

    private struct Page: Decodable {
        let summary: String?
        let genres: [Genre]?
        let screenshots: [Screenshot]?

        private enum CodingKeys: String, CodingKey {
            case summary = "short_description"
            case genres, screenshots
        }
    }

    private struct Genre: Decodable {
        let description: String?
    }

    private struct Screenshot: Decodable {
        let thumbnail: String?

        private enum CodingKeys: String, CodingKey {
            case thumbnail = "path_thumbnail"
        }
    }

    public static func address(appID: Int) -> URL? {
        guard appID > 0 else {
            return nil
        }
        var components = URLComponents()
        components.scheme = "https"
        components.host = host
        components.path = "/api/appdetails"
        components.queryItems = [
            URLQueryItem(name: "appids", value: String(appID)),
            URLQueryItem(name: "filters", value: "basic,genres,screenshots"),
            URLQueryItem(name: "l", value: "english"),
        ]
        return components.url
    }

    public static func read(_ data: Data, appID: Int) -> SteamStorePage? {
        guard let page = (try? JSONDecoder().decode([String: Reply].self, from: data))?[String(appID)]?.data else {
            return nil
        }
        return SteamStorePage(
            summary: page.summary.flatMap(SteamGameDetails.plainText),
            genres: (page.genres ?? []).compactMap { $0.description.flatMap(SteamGameDetails.plainText) }
                .prefix(genreLimit).map { $0 },
            screenshots: (page.screenshots ?? []).compactMap {
                $0.thumbnail.flatMap(SteamGameDetails.imageAddress)
            }
            .prefix(screenshotLimit).map { $0 })
    }
}
