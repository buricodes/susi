public struct AppVersion: Sendable, Hashable, Comparable, CustomStringConvertible {
    static let partCount = 3

    private let parts: [Int]

    public init?(_ text: String) {
        let fields = text.split(separator: ".", omittingEmptySubsequences: false)
        let numbers = fields.compactMap { field in
            field.allSatisfy(\.isASCII) && field.allSatisfy(\.isNumber) ? Int(field) : nil
        }
        guard fields.count == Self.partCount, numbers.count == Self.partCount else {
            return nil
        }
        parts = numbers
    }

    public var description: String {
        parts.map(String.init).joined(separator: ".")
    }

    public static func < (first: AppVersion, second: AppVersion) -> Bool {
        first.parts.lexicographicallyPrecedes(second.parts)
    }
}
