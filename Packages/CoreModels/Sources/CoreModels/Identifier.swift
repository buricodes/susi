public struct Identifier<Kind>: Hashable, Sendable, Codable, CustomStringConvertible {
    public let rawValue: String

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    public init(from decoder: any Decoder) throws {
        rawValue = try decoder.singleValueContainer().decode(String.self)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    public var description: String {
        rawValue
    }
}

public enum IdentifierKind {
    public enum Game {}
    public enum Profile {}
    public enum Runtime {}
    public enum Prefix {}
}

public typealias GameID = Identifier<IdentifierKind.Game>
public typealias ProfileID = Identifier<IdentifierKind.Profile>
public typealias RuntimeID = Identifier<IdentifierKind.Runtime>
public typealias PrefixID = Identifier<IdentifierKind.Prefix>
