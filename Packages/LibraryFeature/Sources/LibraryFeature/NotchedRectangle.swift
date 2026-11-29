import SwiftUI

struct NotchedRectangle: Shape {
    enum Corner {
        case topLeading
        case topTrailing
    }

    var corner = Corner.topLeading
    var notch: CGSize
    var cornerRadius: CGFloat = Glass.cornerRadius
    var innerRadius: CGFloat = 18
    var outerRadius: CGFloat = 14

    func path(in rect: CGRect) -> Path {
        let width = rect.width
        let height = rect.height
        let notchWidth = min(notch.width, width - cornerRadius - outerRadius)
        let notchHeight = min(notch.height, height - cornerRadius - outerRadius)
        var path = Path()
        path.move(to: CGPoint(x: notchWidth + outerRadius, y: 0))
        path.addArc(
            tangent1End: CGPoint(x: width, y: 0), tangent2End: CGPoint(x: width, y: height), radius: cornerRadius)
        path.addArc(
            tangent1End: CGPoint(x: width, y: height), tangent2End: CGPoint(x: 0, y: height), radius: cornerRadius)
        path.addArc(tangent1End: CGPoint(x: 0, y: height), tangent2End: CGPoint(x: 0, y: 0), radius: cornerRadius)
        path.addArc(
            tangent1End: CGPoint(x: 0, y: notchHeight), tangent2End: CGPoint(x: notchWidth, y: notchHeight),
            radius: outerRadius)
        path.addArc(
            tangent1End: CGPoint(x: notchWidth, y: notchHeight), tangent2End: CGPoint(x: notchWidth, y: 0),
            radius: innerRadius)
        path.addArc(
            tangent1End: CGPoint(x: notchWidth, y: 0), tangent2End: CGPoint(x: width, y: 0), radius: outerRadius)
        path.closeSubpath()
        let mirror =
            corner == .topTrailing ? CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: width, ty: 0) : .identity
        return path.applying(mirror.concatenating(CGAffineTransform(translationX: rect.minX, y: rect.minY)))
    }
}

extension View {
    func glassSurface(in shape: some Shape) -> some View {
        background(Glass.panel, in: shape)
            .background(.ultraThinMaterial, in: shape)
            .overlay(shape.stroke(Glass.rule, lineWidth: 1))
    }
}
