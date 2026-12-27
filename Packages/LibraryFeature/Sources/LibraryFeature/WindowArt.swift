import SwiftUI

struct WindowArt: View {
    static let shadowRoom: CGFloat = 60

    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    let isClosed: Bool
    var mark: Image?

    var body: some View {
        ZStack {
            drawing(WindowArtDrawing.drawFrame)
            drawing { WindowArtDrawing.drawLoosePane(carrying: mark, in: $0) }
                .offset(isClosed ? WindowArtShape.closingOffset : .zero)
                .animation(reducesMotion ? nil : .smooth(duration: 0.45), value: isClosed)
        }
        .frame(width: WindowArtShape.canvas.width, height: WindowArtShape.canvas.height)
        .contentShape(Rectangle())
        .accessibilityHidden(true)
    }

    private func drawing(_ draw: @escaping (GraphicsContext) -> Void) -> some View {
        Canvas { context, _ in
            var shifted = context
            shifted.translateBy(x: Self.shadowRoom, y: Self.shadowRoom)
            draw(shifted)
        }
        .padding(-Self.shadowRoom)
    }
}

enum WindowArtShape {
    static let canvas = CGSize(width: 340, height: 316)
    static let centre = CGPoint(x: 152, y: 146)
    static let eyeDistance: Double = 1150
    static let paneSide: Double = 106
    static let gap: Double = 25
    static let cornerRadius: Double = 24
    static let thickness: Double = 22
    static let lift: Double = 74
    static let turn = Angle(degrees: 33).radians
    static let tilt = Angle(degrees: 20).radians
    static let lean = Angle(degrees: -5).radians
    static let near = -(paneSide + gap / 2)
    static let far = gap / 2

    static var closingOffset: CGSize {
        let middle = far + paneSide / 2
        let loose = project(SIMD3(middle, middle, thickness + lift))
        let seated = project(SIMD3(middle, middle, thickness))
        return CGSize(width: seated.x - loose.x, height: seated.y - loose.y)
    }

    static func project(_ point: SIMD3<Double>) -> CGPoint {
        let leaned = SIMD3(
            point.x * cos(lean) - point.y * sin(lean), point.x * sin(lean) + point.y * cos(lean), point.z)
        let turned = SIMD3(
            leaned.x * cos(turn) + leaned.z * sin(turn), leaned.y, leaned.z * cos(turn) - leaned.x * sin(turn))
        let height = turned.y * cos(tilt) + turned.z * sin(tilt)
        let depth = turned.z * cos(tilt) - turned.y * sin(tilt)
        let scale = eyeDistance / (eyeDistance - depth)
        return CGPoint(x: centre.x + turned.x * scale, y: centre.y + height * scale)
    }

    static func outline(at origin: CGPoint, depth: Double) -> [CGPoint] {
        let low = cornerRadius
        let high = paneSide - cornerRadius
        let corners = [
            CGPoint(x: high, y: low), CGPoint(x: high, y: high), CGPoint(x: low, y: high), CGPoint(x: low, y: low),
        ]
        return corners.enumerated().flatMap { index, corner in
            stride(from: 0.0, through: 90, by: 9).map { step in
                let angle = Angle(degrees: Double(index - 1) * 90 + step).radians
                return project(
                    SIMD3(
                        origin.x + corner.x + cornerRadius * cos(angle),
                        origin.y + corner.y + cornerRadius * sin(angle), depth))
            }
        }
    }

    static func hull(of points: [CGPoint]) -> [CGPoint] {
        let sorted = points.sorted { ($0.x, $0.y) < ($1.x, $1.y) }
        return halfHull(sorted) + halfHull(sorted.reversed())
    }

    private static func halfHull(_ points: [CGPoint]) -> [CGPoint] {
        var hull: [CGPoint] = []
        for point in points {
            while hull.count > 1, !turnsLeft(hull[hull.count - 2], hull[hull.count - 1], point) {
                hull.removeLast()
            }
            hull.append(point)
        }
        return hull.dropLast()
    }

    private static func turnsLeft(_ first: CGPoint, _ second: CGPoint, _ third: CGPoint) -> Bool {
        (second.x - first.x) * (third.y - first.y) - (second.y - first.y) * (third.x - first.x) > 0
    }
}

private enum WindowArtDrawing {
    private typealias Shape = WindowArtShape

    private struct Paint {
        let face: [UInt32]
        let edge: [UInt32]
    }

    private static let blueEdge: [UInt32] = [0xD9F3FF, 0x5D9DFB, 0x1C3FAE]
    private static let sky = Paint(face: [0xB9E6FF, 0x5FB0FF, 0x2F74F5], edge: blueEdge)
    private static let violet = Paint(face: [0x93D2FF, 0x458FFF, 0x3A57EA], edge: blueEdge)
    private static let cyan = Paint(face: [0x7FE0FF, 0x379BFB, 0x3560EC], edge: blueEdge)
    private static let white = Paint(face: [0xFFFFFF, 0xF3F8FF, 0xC4D8FF], edge: [0xFFFFFF, 0xB9CFFB, 0x7C9BE8])

    private static let loosePlace = CGPoint(x: Shape.far, y: Shape.far)

    static func drawFrame(in context: GraphicsContext) {
        let places = [
            CGPoint(x: Shape.near, y: Shape.near), CGPoint(x: Shape.far, y: Shape.near),
            CGPoint(x: Shape.near, y: Shape.far),
        ]
        let ground = Shape.hull(of: places.flatMap { Shape.outline(at: $0, depth: -60) })
        drawBlurred(path(ground), colour: Color(hex: 0x050C30).opacity(0.5), radius: 20, in: context)
        let space = path(Shape.outline(at: loosePlace, depth: 0))
        drawBlurred(space, colour: Color(hex: 0x7FD4FF).opacity(0.45), radius: 11, in: context)
        context.fill(space, with: .color(Color(hex: 0x0B1C5C).opacity(0.45)))
        context.stroke(space, with: .color(Color(hex: 0xA9DEFF).opacity(0.75)), lineWidth: 1.4)
        for (place, paint) in zip(places, [sky, violet, cyan]) {
            drawPane(at: place, depth: 0, paint: paint, in: context)
        }
    }

    static func drawLoosePane(carrying mark: Image?, in context: GraphicsContext) {
        let shadow = path(Shape.outline(at: loosePlace, depth: Shape.thickness + 30))
        drawBlurred(shadow, colour: Color(hex: 0x040A2C).opacity(0.4), radius: 11, in: context)
        drawPane(at: loosePlace, depth: Shape.lift, paint: white, in: context)
        if let mark {
            draw(mark, in: context)
        } else {
            context.stroke(
                plus, with: .color(Color(hex: 0x2358E6)), style: StrokeStyle(lineWidth: 9.5, lineCap: .round))
        }
    }

    private static func draw(_ mark: Image, in context: GraphicsContext) {
        let side: Double = 58
        let start = Shape.far + (Shape.paneSide - side) / 2
        let depth = Shape.lift + Shape.thickness
        let origin = Shape.project(SIMD3(start, start, depth))
        let across = Shape.project(SIMD3(start + side, start, depth))
        let down = Shape.project(SIMD3(start, start + side, depth))
        var flat = context
        flat.concatenate(
            CGAffineTransform(
                a: (across.x - origin.x) / side, b: (across.y - origin.y) / side, c: (down.x - origin.x) / side,
                d: (down.y - origin.y) / side, tx: origin.x, ty: origin.y))
        flat.draw(mark.resizable(), in: CGRect(x: 0, y: 0, width: side, height: side))
    }

    private static var plus: Path {
        let middle = Shape.far + Shape.paneSide / 2
        let reach: Double = 21
        let depth = Shape.lift + Shape.thickness
        var path = Path()
        for arm in [SIMD3(reach, 0, 0), SIMD3(0, reach, 0)] {
            path.move(to: Shape.project(SIMD3(middle, middle, depth) - arm))
            path.addLine(to: Shape.project(SIMD3(middle, middle, depth) + arm))
        }
        return path
    }

    private static func drawPane(at place: CGPoint, depth: Double, paint: Paint, in context: GraphicsContext) {
        let front = Shape.outline(at: place, depth: depth + Shape.thickness)
        let face = path(front)
        let body = path(Shape.hull(of: front + Shape.outline(at: place, depth: depth)))
        context.fill(body, with: shading(Gradient(colors: paint.edge.map(Color.init(hex:))), over: body))
        context.fill(face, with: shading(Gradient(colors: paint.face.map(Color.init(hex:))), over: face))
        let shine = Gradient(stops: [
            .init(color: .white.opacity(0.4), location: 0), .init(color: .white.opacity(0.1), location: 0.44),
            .init(color: .clear, location: 0.45),
        ])
        context.fill(face, with: shading(shine, over: face))
        context.stroke(face, with: .color(.white.opacity(0.62)), lineWidth: 1.4)
    }

    private static func shading(_ gradient: Gradient, over path: Path) -> GraphicsContext.Shading {
        let box = path.boundingRect
        return .linearGradient(
            gradient, startPoint: CGPoint(x: box.minX + box.width * 0.1, y: box.minY),
            endPoint: CGPoint(x: box.minX + box.width * 0.8, y: box.maxY))
    }

    private static func drawBlurred(_ path: Path, colour: Color, radius: CGFloat, in context: GraphicsContext) {
        var soft = context
        soft.addFilter(.blur(radius: radius))
        soft.fill(path, with: .color(colour))
    }

    private static func path(_ points: [CGPoint]) -> Path {
        Path { path in
            path.addLines(points)
            path.closeSubpath()
        }
    }
}
