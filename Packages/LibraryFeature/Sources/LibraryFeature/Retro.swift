import SwiftUI

enum Retro {
    static let desk = Color(hex: 0xD6CFBC)
    static let face = Color(hex: 0xE6E0CF)
    static let panel = Color(hex: 0xEBE6D6)
    static let field = Color(hex: 0xFBF8EF)
    static let pressedFace = Color(hex: 0xF2EEE2)
    static let stripe = Color(hex: 0xF1EDE1)
    static let inactiveTab = Color(hex: 0xDDD7C5)
    static let ink = Color(hex: 0x1D2726)
    static let muted = Color(hex: 0x4B5553)
    static let disabled = Color(hex: 0x8A8473)
    static let highlight = Color(hex: 0xFFFDF5)
    static let shadow = Color(hex: 0x3B3A33)
    static let rule = Color(hex: 0xA29C8A)
    static let teal = Color(hex: 0x2B6159)
    static let headerTeal = Color(hex: 0x1F4A45)
    static let headerText = Color(hex: 0xEFE9D8)
    static let titleBlue = Color(hex: 0x3A6797)
    static let errorTint = Color(hex: 0xF6DCD6)
    static let warningTint = Color(hex: 0xF4EAD0)
    static let consoleBackground = Color(hex: 0x1D2726)
    static let consoleText = Color(hex: 0xD8F0E8)
    static let steamTile = Color(hex: 0x1F3A52)
    static let tiles = [Color(hex: 0x006267), Color(hex: 0x76382E), Color(hex: 0x3C6034), Color(hex: 0x344868)]

    static let bodySize: CGFloat = 12
    static let body = Font.custom("Tahoma", size: bodySize)
    static let bold = Font.custom("Tahoma", size: bodySize).bold()
    static let small = Font.custom("Tahoma", size: 11)
    static let mono = Font.custom("Courier New", size: 11)

    static func heading(_ size: CGFloat) -> Font {
        .custom("Pixelify Sans", size: size)
    }

    static func colour(of kind: GameActivity.Kind) -> Color {
        switch kind {
        case .ready: Color(hex: 0xA29C8A)
        case .busy: Color(hex: 0xC07A00)
        case .running: Color(hex: 0x2F7D3A)
        case .ended: Color(hex: 0x3A6797)
        case .bad: Color(hex: 0xB3261E)
        }
    }

    static func tile(for title: String) -> Color {
        tiles[title.count % tiles.count]
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255)
    }
}
