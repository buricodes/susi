import SwiftUI

enum Bevel {
    case raised
    case sunken
    case pressed
    case thin
    case teal

    private struct Ring {
        let topLeft: Color
        let bottomRight: Color?
    }

    private var rings: [Ring] {
        switch self {
        case .raised:
            [
                Ring(topLeft: Retro.highlight, bottomRight: Retro.shadow),
                Ring(topLeft: Retro.pressedFace, bottomRight: Retro.disabled),
            ]
        case .sunken:
            [
                Ring(topLeft: Retro.disabled, bottomRight: Retro.highlight),
                Ring(topLeft: Retro.shadow, bottomRight: Retro.face),
            ]
        case .pressed:
            [
                Ring(topLeft: Retro.shadow, bottomRight: Retro.highlight),
                Ring(topLeft: Retro.disabled, bottomRight: nil),
            ]
        case .thin:
            [Ring(topLeft: Retro.disabled, bottomRight: Retro.highlight)]
        case .teal:
            [
                Ring(topLeft: Color(hex: 0x6FA59C), bottomRight: Color(hex: 0x0F2624)),
                Ring(topLeft: Color(hex: 0x3F7D73), bottomRight: Color(hex: 0x1A3F3A)),
            ]
        }
    }

    func draw(in context: GraphicsContext, size: CGSize) {
        for (inset, ring) in rings.enumerated().map({ (CGFloat($0.offset), $0.element) }) {
            let width = size.width - inset * 2
            let height = size.height - inset * 2
            if let bottomRight = ring.bottomRight {
                context.fill(
                    Path(CGRect(x: inset, y: size.height - inset - 1, width: width, height: 1)),
                    with: .color(bottomRight))
                context.fill(
                    Path(CGRect(x: size.width - inset - 1, y: inset, width: 1, height: height)),
                    with: .color(bottomRight))
            }
            context.fill(Path(CGRect(x: inset, y: inset, width: width - 1, height: 1)), with: .color(ring.topLeft))
            context.fill(Path(CGRect(x: inset, y: inset, width: 1, height: height - 1)), with: .color(ring.topLeft))
        }
    }
}

extension View {
    func bevel(_ bevel: Bevel) -> some View {
        overlay { Canvas { context, size in bevel.draw(in: context, size: size) }.allowsHitTesting(false) }
    }

    func bevelled(_ bevel: Bevel, fill: Color = Retro.face) -> some View {
        background(fill).bevel(bevel)
    }

    func dropShadow(offset: CGFloat) -> some View {
        background(Rectangle().fill(Retro.shadow.opacity(0.32)).offset(x: offset, y: offset))
    }
}
