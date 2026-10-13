import Foundation

public protocol Redacting: Sendable {
    func redact(_ text: String) -> String
}

public struct Redactor: Redacting {
    private static let sensitiveWords = [
        "password", "passwd", "token", "secret", "api[_-]?key", "session[_-]?id", "cookie", "login[_-]?secure",
    ]
    private static let sensitiveName = "[A-Za-z0-9_-]*(?:\(sensitiveWords.joined(separator: "|")))[A-Za-z0-9_-]*"
    private static let quotedOrBareValue = "(?:\"[^\"]*\"|'[^']*'|[^\\s,;&\"']+)"
    private static let minimumSecretLength = 4

    private static let credentialPatterns: [(pattern: String, template: String)] = [
        ("(?i)(authorization[\"']?\\s*[:=]\\s*)(?:\"[^\"]*\"|'[^']*'|[^\\r\\n]+)", "$1[REDACTED]"),
        ("(?i)([\"']?(?<![A-Za-z0-9_-])\(sensitiveName)[\"']?\\s*[=:]\\s*)\(quotedOrBareValue)", "$1[REDACTED]"),
        ("eyJ[A-Za-z0-9_-]+\\.[A-Za-z0-9_-]+\\.[A-Za-z0-9_-]+", "[REDACTED_TOKEN]"),
        ("\\b7656119\\d{10}\\b", "[REDACTED_STEAM_ID]"),
        ("(?<![A-Za-z0-9._%+-])[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}", "[REDACTED_EMAIL]"),
    ]

    private let rules: [RedactionRule]

    public init(homeDirectory: URL, userName: String, environment: [String: String]) throws {
        rules =
            try Self.environmentValueRules(environment)
            + Self.credentialPatterns.map { try RedactionRule(pattern: $0.pattern, template: $0.template) }
            + Self.personalRules(homeDirectory: homeDirectory, userName: userName)
    }

    public func redact(_ text: String) -> String {
        rules.reduce(text) { redacted, rule in rule.apply(to: redacted) }
    }

    private static func environmentValueRules(_ environment: [String: String]) throws -> [RedactionRule] {
        let isSensitive = try RedactionRule(pattern: "(?i)^\(sensitiveName)$", template: "")
        return
            try environment
            .filter { name, value in value.count >= minimumSecretLength && isSensitive.matches(name) }
            .map(\.value)
            .sorted { $0.count > $1.count }
            .map { try RedactionRule(literal: $0, template: "[REDACTED]") }
    }

    private static func personalRules(homeDirectory: URL, userName: String) throws -> [RedactionRule] {
        let home = NSRegularExpression.escapedPattern(for: homeDirectory.standardizedFileURL.path)
        var rules = [try RedactionRule(pattern: "\(home)(?=/|\\\\|\\s|[\"']|$)", template: "~")]
        if !userName.isEmpty {
            let user = NSRegularExpression.escapedPattern(for: userName)
            rules.append(
                try RedactionRule(pattern: "(?i)(?<![A-Za-z0-9_.-])\(user)(?![A-Za-z0-9_-])", template: "[USER]"))
        }
        return rules
    }
}
