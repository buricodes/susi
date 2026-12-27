import Foundation

struct SteamKeyValues: Equatable {
    enum Value: Equatable {
        case text(String)
        case section(SteamKeyValues)
    }

    static let maximumDepth = 32

    private let values: [String: Value]

    func text(_ key: String) -> String? {
        guard case .text(let text) = values[key.lowercased()] else {
            return nil
        }
        return text
    }

    func section(_ key: String) -> SteamKeyValues? {
        guard case .section(let section) = values[key.lowercased()] else {
            return nil
        }
        return section
    }

    var sections: [SteamKeyValues] {
        values.keys.sorted().compactMap { section($0) }
    }

    static func parse(_ source: String) -> SteamKeyValues? {
        var parser = Parser(source)
        return parser.section(depth: 0, closedByBrace: false)
    }

    private struct Parser {
        enum Token: Equatable {
            case open
            case close
            case string(String)
        }

        private let characters: [Character]
        private var position = 0

        init(_ source: String) {
            characters = Array(source)
        }

        mutating func section(depth: Int, closedByBrace: Bool) -> SteamKeyValues? {
            var values: [String: Value] = [:]
            while let token = nextToken() {
                guard case .string(let key) = token else {
                    return token == .close && closedByBrace ? SteamKeyValues(values: values) : nil
                }
                guard let value = value(depth: depth) else {
                    return nil
                }
                values[key.lowercased()] = values[key.lowercased()] ?? value
            }
            return closedByBrace ? nil : SteamKeyValues(values: values)
        }

        private mutating func value(depth: Int) -> Value? {
            switch nextToken() {
            case .string(let text):
                return .text(text)
            case .open where depth < SteamKeyValues.maximumDepth:
                return section(depth: depth + 1, closedByBrace: true).map(Value.section)
            default:
                return nil
            }
        }

        private mutating func nextToken() -> Token? {
            skipSpaceAndComments()
            guard position < characters.count else {
                return nil
            }
            let character = characters[position]
            position += 1
            switch character {
            case "{":
                return .open
            case "}":
                return .close
            case "\"":
                return quoted().map(Token.string)
            default:
                return .string(String(character) + unquoted())
            }
        }

        private mutating func skipSpaceAndComments() {
            while position < characters.count {
                if characters[position].isWhitespace {
                    position += 1
                } else if characters[position...].starts(with: "//") {
                    while position < characters.count, !characters[position].isNewline {
                        position += 1
                    }
                } else {
                    return
                }
            }
        }

        private mutating func quoted() -> String? {
            var text = ""
            while position < characters.count {
                let character = characters[position]
                position += 1
                switch character {
                case "\"":
                    return text
                case "\\" where position < characters.count:
                    text.append(Self.unescaped(characters[position]))
                    position += 1
                default:
                    text.append(character)
                }
            }
            return nil
        }

        private mutating func unquoted() -> String {
            var text = ""
            while position < characters.count, !characters[position].isWhitespace,
                !"{}\"".contains(characters[position])
            {
                text.append(characters[position])
                position += 1
            }
            return text
        }

        private static func unescaped(_ character: Character) -> Character {
            switch character {
            case "n": "\n"
            case "t": "\t"
            default: character
            }
        }
    }
}
