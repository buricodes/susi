import SwiftUI

enum PixelPath {
    private static let commands = Set("MmLlHhVvZz")
    private static let separators = Set(" ,")

    private enum Token: Equatable {
        case command(Character)
        case number(CGFloat)
    }

    static func parse(_ text: String) -> Path? {
        guard var tokens = tokenise(text)?[...] else {
            return nil
        }
        var path = Path()
        var point = CGPoint.zero
        var command: Character?
        while let token = tokens.first {
            if case .command(let next) = token {
                tokens = tokens.dropFirst()
                command = next
                if next.uppercased() == "Z" {
                    path.closeSubpath()
                    point = path.currentPoint ?? point
                    continue
                }
            }
            guard let current = command, current.uppercased() == "M" || path.currentPoint != nil,
                let moved = step(current, from: point, tokens: &tokens)
            else {
                return nil
            }
            if current.uppercased() == "M" {
                path.move(to: moved)
                command = current.isLowercase ? "l" : "L"
            } else {
                path.addLine(to: moved)
            }
            point = moved
        }
        return path
    }

    private static func step(_ command: Character, from point: CGPoint, tokens: inout ArraySlice<Token>) -> CGPoint? {
        let origin = command.isLowercase ? point : .zero
        switch command.uppercased() {
        case "M", "L":
            guard let horizontal = number(&tokens), let vertical = number(&tokens) else {
                return nil
            }
            return CGPoint(x: origin.x + horizontal, y: origin.y + vertical)
        case "H":
            return number(&tokens).map { CGPoint(x: origin.x + $0, y: point.y) }
        case "V":
            return number(&tokens).map { CGPoint(x: point.x, y: origin.y + $0) }
        default:
            return nil
        }
    }

    private static func number(_ tokens: inout ArraySlice<Token>) -> CGFloat? {
        guard case .number(let value) = tokens.first else {
            return nil
        }
        tokens = tokens.dropFirst()
        return value
    }

    private static func tokenise(_ text: String) -> [Token]? {
        var tokens: [Token] = []
        var number = ""
        func flush() {
            if let value = Double(number) {
                tokens.append(.number(CGFloat(value)))
            }
            number = ""
        }
        for character in text {
            if commands.contains(character) {
                flush()
                tokens.append(.command(character))
            } else if character == "-" || (character == "." && number.contains(".")) {
                flush()
                number = String(character)
            } else if character.isASCII && (character.isNumber || character == ".") {
                number.append(character)
            } else if separators.contains(character) {
                flush()
            } else {
                return nil
            }
        }
        flush()
        return tokens
    }
}
