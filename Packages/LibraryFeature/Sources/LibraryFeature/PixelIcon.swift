import SwiftUI

struct PixelShape {
    let path: Path
    let fill: Color?
    let stroke: Color?
    let lineWidth: CGFloat

    static func path(_ data: String, fill: Color? = nil, stroke: Color? = nil, width: CGFloat = 1) -> PixelShape {
        PixelShape(path: PixelPath.parse(data) ?? Path(), fill: fill, stroke: stroke, lineWidth: width)
    }

    static func circle(
        _ centre: CGPoint, radius: CGFloat, fill: Color? = nil, stroke: Color? = nil, width: CGFloat = 1
    ) -> PixelShape {
        let box = CGRect(x: centre.x - radius, y: centre.y - radius, width: radius * 2, height: radius * 2)
        return PixelShape(path: Path(ellipseIn: box), fill: fill, stroke: stroke, lineWidth: width)
    }

    static func arc(
        _ centre: CGPoint, radius: CGFloat, degrees: ClosedRange<Double>, stroke: Color, width: CGFloat
    ) -> PixelShape {
        var path = Path()
        path.addArc(
            center: centre, radius: radius, startAngle: .degrees(degrees.lowerBound),
            endAngle: .degrees(degrees.upperBound), clockwise: false)
        return PixelShape(path: path, fill: nil, stroke: stroke, lineWidth: width)
    }
}

struct PixelIcon {
    static let ink = Retro.ink
    static let teal = Retro.teal
    static let blue = Retro.titleBlue
    static let amber = Color(hex: 0xE8B84A)
    static let red = Color(hex: 0xB3261E)
    static let green = Color(hex: 0x2F7D3A)
    static let white = Color.white

    let viewBox: CGFloat
    let size: CGFloat
    let shapes: [PixelShape]

    init(size: CGFloat = 16, viewBox: CGFloat = 16, _ shapes: [PixelShape]) {
        self.viewBox = viewBox
        self.size = size
        self.shapes = shapes
    }

    func sized(_ newSize: CGFloat) -> PixelIcon {
        PixelIcon(size: newSize, viewBox: viewBox, shapes)
    }
}

struct PixelIconView: View {
    let icon: PixelIcon

    init(_ icon: PixelIcon) {
        self.icon = icon
    }

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / icon.viewBox, y: size.height / icon.viewBox)
            for shape in icon.shapes {
                if let fill = shape.fill {
                    context.fill(shape.path, with: .color(fill))
                }
                if let stroke = shape.stroke {
                    context.stroke(
                        shape.path, with: .color(stroke),
                        style: StrokeStyle(lineWidth: shape.lineWidth, lineJoin: .miter))
                }
            }
        }
        .frame(width: icon.size, height: icon.size)
        .accessibilityHidden(true)
    }
}
