import AppKit

enum Contact {
    static let email = "buricodess@gmail.com"
    static let sourcePage = URL(string: "https://github.com/buricodes/susi")

    static var question: URL? {
        address(subject: "Question about Susi")
    }

    static func review(stars: Int, note: String, version: String) -> URL? {
        address(subject: "Susi review: \(stars) out of 5", body: "\(note)\n\nSusi \(version)")
    }

    static func address(subject: String, body: String? = nil) -> URL? {
        filled(
            "mailto:\(email)",
            [URLQueryItem(name: "subject", value: subject)]
                + (body.map { [URLQueryItem(name: "body", value: $0)] } ?? []))
    }

    static func filled(_ base: String, _ items: [URLQueryItem]) -> URL? {
        var components = URLComponents(string: base)
        components?.queryItems = items
        let query = components?.percentEncodedQuery?.replacing("+", with: "%2B")
        components?.percentEncodedQuery = query
        return components?.url
    }
}

extension AppModel {
    func openToSend(_ address: URL?) {
        if address.map(NSWorkspace.shared.open) != true {
            problem = "Nothing on this Mac could open this. Write to \(Contact.email) instead."
        }
    }
}
