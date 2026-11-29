import SwiftUI

enum Glass {
    static let ink = Color.white
    static let muted = Color.white.opacity(0.68)
    static let faint = Color.white.opacity(0.4)
    static let accent = Color(hex: 0x8FB8FF)
    static let primaryFill = Color.white
    static let primaryText = Color(hex: 0x0B0E18)
    static let window = Color(hex: 0x07080D)
    static let panel = Color.white.opacity(0.07)
    static let field = Color.white.opacity(0.06)
    static let raised = Color.white.opacity(0.11)
    static let selected = Color.white.opacity(0.15)
    static let stripe = Color.white.opacity(0.03)
    static let rule = Color.white.opacity(0.12)
    static let errorTint = Color(hex: 0xFF7A52).opacity(0.12)
    static let warningTint = Color(hex: 0xF5B547).opacity(0.13)
    static let noteTint = Color.white.opacity(0.06)
    static let consoleBackground = Color.black.opacity(0.38)
    static let consoleText = Color(hex: 0xD8F0E8)
    static let steamTile = Color(hex: 0x1B2838)
    static let tiles = [Color(hex: 0x4E7A3A), Color(hex: 0xC2571A), Color(hex: 0x2F6FB0), Color(hex: 0x6A3FB5)]

    static let cornerRadius: CGFloat = 20
    static let body = Font.system(size: 13)
    static let bold = Font.system(size: 13, weight: .semibold)
    static let small = Font.system(size: 11.5)
    static let mono = Font.system(size: 12, design: .monospaced)

    static func heading(_ size: CGFloat) -> Font {
        .system(size: size, weight: .semibold)
    }

    static func colour(of kind: GameActivity.Kind) -> Color {
        switch kind {
        case .ready: Color.white.opacity(0.78)
        case .busy: Color(hex: 0xFFD58A)
        case .running: Color(hex: 0x8CF0C4)
        case .ended: Color.white.opacity(0.6)
        case .bad: Color(hex: 0xFFAA8C)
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

extension View {
    func glassSurface(cornerRadius: CGFloat = Glass.cornerRadius) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return background(Glass.panel, in: shape)
            .background(.ultraThinMaterial, in: shape)
            .overlay(shape.strokeBorder(Glass.rule))
    }

    func glassInset(fill: Color = Glass.field, cornerRadius: CGFloat = 12) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return background(fill, in: shape).overlay(shape.strokeBorder(Glass.rule))
    }

    func glassOutline(cornerRadius: CGFloat = 8) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return clipShape(shape).overlay(shape.strokeBorder(Glass.rule))
    }
}

struct Wallpaper: View {
    private struct Glow {
        let colour: UInt32
        let centre: UnitPoint
        let size: CGFloat
        let strength: Double
    }

    private let glows = [
        Glow(colour: 0x2B5BFF, centre: UnitPoint(x: 0.1, y: 0.05), size: 0.7, strength: 0.5),
        Glow(colour: 0x8A3CFF, centre: UnitPoint(x: 0.95, y: 0.1), size: 0.6, strength: 0.45),
        Glow(colour: 0x00B39A, centre: UnitPoint(x: 0.5, y: 1.05), size: 0.75, strength: 0.4),
        Glow(colour: 0xFF7A3D, centre: UnitPoint(x: 0.85, y: 0.95), size: 0.4, strength: 0.35),
    ]

    var body: some View {
        GeometryReader { geometry in
            let side = max(geometry.size.width, geometry.size.height)
            ZStack {
                Glass.window
                ForEach(glows.indices, id: \.self) { index in
                    let glow = glows[index]
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color(hex: glow.colour).opacity(glow.strength), .clear], center: .center,
                                startRadius: 0, endRadius: side * glow.size / 2)
                        )
                        .frame(width: side * glow.size, height: side * glow.size)
                        .position(
                            x: geometry.size.width * glow.centre.x, y: geometry.size.height * glow.centre.y)
                }
            }
            .drawingGroup()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
