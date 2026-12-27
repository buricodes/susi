import SwiftUI

struct GlassIcon {
    private static let green = Color(hex: 0x8CF0C4)
    private static let amber = Color(hex: 0xFFD58A)
    private static let red = Color(hex: 0xFFAA8C)

    let symbol: String
    var size: CGFloat = 14
    var colour: Color?

    func sized(_ newSize: CGFloat) -> GlassIcon {
        GlassIcon(symbol: symbol, size: newSize, colour: colour)
    }

    static let program = GlassIcon(symbol: "macwindow", size: 32)
    static let information = GlassIcon(symbol: "info.circle.fill", size: 28, colour: Glass.accent)
    static let note = GlassIcon(symbol: "info.circle", colour: Glass.muted)
    static let warning = GlassIcon(symbol: "exclamationmark.triangle.fill", colour: amber)
    static let largeWarning = GlassIcon(symbol: "exclamationmark.triangle.fill", size: 28, colour: amber)
    static let done = GlassIcon(symbol: "checkmark.circle.fill", colour: green)
    static let error = GlassIcon(symbol: "xmark.octagon.fill", colour: red)
    static let largeError = GlassIcon(symbol: "xmark.octagon.fill", size: 28, colour: red)
    static let pending = GlassIcon(symbol: "circle.dotted", colour: Glass.faint)
    static let check = GlassIcon(symbol: "checkmark", size: 10)
    static let lock = GlassIcon(symbol: "lock.fill", colour: green)
    static let setup = GlassIcon(symbol: "shippingbox.fill", size: 28, colour: Glass.accent)
    static let close = GlassIcon(symbol: "xmark", size: 11)
    static let play = GlassIcon(symbol: "play.fill")
    static let stop = GlassIcon(symbol: "stop.fill")
    static let download = GlassIcon(symbol: "arrow.down.circle")
    static let refresh = GlassIcon(symbol: "arrow.clockwise", size: 12)
    static let gear = GlassIcon(symbol: "slider.horizontal.3")
    static let folder = GlassIcon(symbol: "folder")
    static let grid = GlassIcon(symbol: "square.grid.2x2")
    static let list = GlassIcon(symbol: "list.bullet")
    static let dropDown = GlassIcon(symbol: "chevron.down", size: 10)
    static let search = GlassIcon(symbol: "magnifyingglass", colour: Glass.muted)
    static let library = GlassIcon(symbol: "square.grid.2x2")
    static let apps = GlassIcon(symbol: "briefcase")
    static let chip = GlassIcon(symbol: "flask")
    static let diagnostics = GlassIcon(symbol: "waveform.path.ecg")
    static let retry = GlassIcon(symbol: "arrow.triangle.2.circlepath")
    static let coffee = GlassIcon(symbol: "cup.and.saucer", colour: Color(hex: 0xFFDD00))
    static let back = GlassIcon(symbol: "chevron.left", size: 12)
}

struct GlassIconView: View {
    let icon: GlassIcon

    init(_ icon: GlassIcon) {
        self.icon = icon
    }

    var body: some View {
        symbol
            .frame(width: icon.size, height: icon.size)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var symbol: some View {
        let image = Image(systemName: icon.symbol).font(.system(size: icon.size * 0.85, weight: .semibold))
        if let colour = icon.colour {
            image.foregroundStyle(colour)
        } else {
            image
        }
    }
}
