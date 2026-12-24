import Foundation

enum EpicText {
    static func title(_ text: String) -> String {
        replacing(#"\?(?=[\s:,]|$)"#, in: shared(text), with: "")
    }

    static func summary(_ text: String) -> String {
        replacing(#"(?<=\w)\?(?=\s\p{Ll}|:)"#, in: shared(text), with: "")
    }

    private static func shared(_ text: String) -> String {
        replacing(#"(?<=\w)\?(?=\p{Ll})"#, in: replacing(#" \? "#, in: text, with: " - "), with: "’")
    }

    private static func replacing(_ pattern: String, in text: String, with replacement: String) -> String {
        text.replacingOccurrences(of: pattern, with: replacement, options: .regularExpression)
    }
}
