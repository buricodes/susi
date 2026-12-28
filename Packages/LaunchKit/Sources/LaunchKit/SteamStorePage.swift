import Foundation

public struct SteamScreenshot: Sendable, Hashable {
    public let thumbnail: URL
    public let full: URL
}

public struct SteamStorePage: Sendable, Equatable {
    public let summary: String?
    public let genres: [String]
    public let screenshots: [SteamScreenshot]
    public let details: SteamStoreDetails

    public static let host = "store.steampowered.com"
    static let filters =
        "basic,genres,screenshots,developers,publishers,release_date,categories,content_descriptors"
    static let screenshotLimit = 6
    static let genreLimit = 3

    private struct Reply: Decodable {
        let data: Page?
    }

    private struct Page: Decodable {
        let summary: String?
        let genres: [Genre]?
        let screenshots: [Screenshot]?
        let minimum: String?
        let recommended: String?
        let developers: [String]?
        let publishers: [String]?
        let release: Release?
        let categories: [Category]?
        let controller: String?
        let age: Int?
        let content: ContentNotes?
        let languages: String?
        let account: String?

        private enum CodingKeys: String, CodingKey {
            case summary = "short_description"
            case genres, screenshots, developers, publishers, categories
            case requirements = "pc_requirements"
            case release = "release_date"
            case controller = "controller_support"
            case age = "required_age"
            case content = "content_descriptors"
            case languages = "supported_languages"
            case account = "ext_user_account_notice"
        }

        init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            summary = try? values.decode(String.self, forKey: .summary)
            genres = try? values.decode([Genre].self, forKey: .genres)
            screenshots = try? values.decode([Screenshot].self, forKey: .screenshots)
            let requirements = try? values.decode([String: String].self, forKey: .requirements)
            minimum = requirements?["minimum"]
            recommended = requirements?["recommended"]
            developers = try? values.decode([String].self, forKey: .developers)
            publishers = try? values.decode([String].self, forKey: .publishers)
            release = try? values.decode(Release.self, forKey: .release)
            categories = try? values.decode([Category].self, forKey: .categories)
            controller = try? values.decode(String.self, forKey: .controller)
            age =
                (try? values.decode(Int.self, forKey: .age))
                ?? (try? values.decode(String.self, forKey: .age)).flatMap(Int.init)
            content = try? values.decode(ContentNotes.self, forKey: .content)
            languages = try? values.decode(String.self, forKey: .languages)
            account = try? values.decode(String.self, forKey: .account)
        }

        var details: SteamStoreDetails {
            var details = SteamStoreDetails()
            details.minimum = minimum.map(SteamRequirements.init)
            details.recommended = recommended.map(SteamRequirements.init)
            details.developers = (developers ?? []).compactMap(SteamGameDetails.plainText)
            details.publishers = (publishers ?? []).compactMap(SteamGameDetails.plainText)
            details.releaseDate = release?.date.flatMap(SteamGameDetails.plainText)?.replacing(",", with: "")
            details.categories = Set((categories ?? []).compactMap(\.id))
            details.controller = controller == "full" ? .full : controller == "partial" ? .partial : nil
            details.ageRating = age.flatMap { $0 > 0 ? $0 : nil }
            details.contentNotes = content?.notes.flatMap(SteamGameDetails.plainText)
            details.extraAccount = account?.split(separator: "(").first.flatMap {
                SteamGameDetails.plainText(String($0))
            }
            details.readLanguages(languages ?? "")
            return details
        }
    }

    private struct Release: Decodable {
        let date: String?
    }

    private struct Category: Decodable {
        let id: Int?
    }

    private struct ContentNotes: Decodable {
        let notes: String?
    }

    private struct Genre: Decodable {
        let description: String?
    }

    private struct Screenshot: Decodable {
        let thumbnail: String?
        let full: String?

        private enum CodingKeys: String, CodingKey {
            case thumbnail = "path_thumbnail"
            case full = "path_full"
        }

        var checked: SteamScreenshot? {
            guard let thumbnail = thumbnail.flatMap(SteamGameDetails.imageAddress) else {
                return nil
            }
            return SteamScreenshot(
                thumbnail: thumbnail, full: full.flatMap(SteamGameDetails.imageAddress) ?? thumbnail)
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
            URLQueryItem(name: "filters", value: filters),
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
            screenshots: (page.screenshots ?? []).compactMap(\.checked).prefix(screenshotLimit).map { $0 },
            details: page.details)
    }
}
