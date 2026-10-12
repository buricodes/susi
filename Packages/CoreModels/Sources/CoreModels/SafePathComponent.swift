import Foundation

public struct SafePathComponent: Hashable, Sendable, CustomStringConvertible {
    private static let forbidden = CharacterSet(charactersIn: "/\\:").union(.controlCharacters).union(.newlines)

    public let value: String

    public init?(_ value: String) {
        guard !value.isEmpty, value != ".", value != "..", value.rangeOfCharacter(from: Self.forbidden) == nil else {
            return nil
        }
        self.value = value
    }

    public var description: String {
        value
    }
}
