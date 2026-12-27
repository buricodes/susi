import Foundation

struct RedactionRule: Sendable {
    let expression: NSRegularExpression
    let template: String

    init(pattern: String, template: String) throws {
        self.expression = try NSRegularExpression(pattern: pattern)
        self.template = template
    }

    init(literal: String, template: String) throws {
        try self.init(
            pattern: NSRegularExpression.escapedPattern(for: literal),
            template: NSRegularExpression.escapedTemplate(for: template))
    }

    func apply(to text: String) -> String {
        expression.stringByReplacingMatches(
            in: text, range: NSRange(text.startIndex..., in: text), withTemplate: template)
    }

    func matches(_ text: String) -> Bool {
        expression.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }
}
