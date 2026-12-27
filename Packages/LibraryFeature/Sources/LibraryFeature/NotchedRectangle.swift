import SwiftUI

struct NotchedRectangle: Shape {
    var notch: CGSize
    var cornerRadius: CGFloat = Glass.cornerRadius
    var innerRadius: CGFloat = 24
    var outerRadius: CGFloat = 18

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
        return path.applying(CGAffineTransform(translationX: rect.minX, y: rect.minY))
    }
}
