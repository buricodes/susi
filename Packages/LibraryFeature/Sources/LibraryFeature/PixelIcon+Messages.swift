import SwiftUI

extension PixelIcon {
    static let program = PixelIcon(
        size: 32, viewBox: 32,
        [
            .path("M3 5h26v20H3z", fill: Retro.face, stroke: ink, width: 1.5), .path("M3 5h26v4H3z", fill: blue),
            .path("M7 13h8v8H7z", fill: teal), .path("M18 14h7M18 17h7M18 20h5", stroke: ink, width: 1.5),
        ])
    static let information = PixelIcon(
        size: 32, viewBox: 32,
        [
            .circle(CGPoint(x: 16, y: 16), radius: 14, fill: blue, stroke: ink, width: 1.5),
            .path("M14 13h4v11h-4zM14 7.5h4v3.5h-4z", fill: white),
        ])
    static let note = PixelIcon([
        .circle(CGPoint(x: 8, y: 8), radius: 7, fill: blue, stroke: ink),
        .path("M7 6.5h2V12H7zM7 3.5h2v2H7z", fill: white),
    ])
    static let warning = PixelIcon([
        .path("M8 1.5L15 14H1z", fill: amber, stroke: ink),
        .path("M7.2 5.5h1.6v4.5H7.2zM7.2 11h1.6v1.6H7.2z", fill: ink),
    ])
    static let largeWarning = PixelIcon(
        size: 32, viewBox: 32,
        [
            .path("M16 3L30 28H2z", fill: amber, stroke: ink, width: 1.5),
            .path("M14.5 11h3v9h-3zM14.5 22h3v3h-3z", fill: ink),
        ])
    static let done = PixelIcon([
        .circle(CGPoint(x: 8, y: 8), radius: 7, fill: green, stroke: ink),
        .path("M4.5 8.2l2.3 2.3 4.7-4.7", stroke: white, width: 1.8),
    ])
    static let error = PixelIcon([
        .circle(CGPoint(x: 8, y: 8), radius: 7, fill: red, stroke: ink),
        .path("M5.5 5.5l5 5M10.5 5.5l-5 5", stroke: white, width: 1.8),
    ])
    static let largeError = PixelIcon(
        size: 32, viewBox: 32,
        [
            .circle(CGPoint(x: 16, y: 16), radius: 14, fill: red, stroke: ink, width: 1.5),
            .path("M10.5 10.5l11 11M21.5 10.5l-11 11", stroke: white, width: 3),
        ])
    static let pending = PixelIcon([.circle(CGPoint(x: 8, y: 8), radius: 5, fill: Retro.rule, stroke: ink)])
    static let check = PixelIcon(size: 11, [.path("M3 8l3 3 7-7", stroke: ink, width: 2)])
    static let lock = PixelIcon(size: 14, [.path("M4 7h8v7H4z", fill: amber, stroke: ink), shackle])
    static let setup = PixelIcon(
        size: 32, viewBox: 32,
        [
            .path("M4 6h24v18H4z", fill: Retro.face, stroke: ink, width: 1.5), .path("M4 6h24v4H4z", fill: blue),
            .path("M13 13h6v5h3l-6 5-6-5h3z", fill: teal, stroke: ink),
        ])

    private static var shackle: PixelShape {
        var path = Path()
        path.move(to: CGPoint(x: 5.5, y: 7))
        path.addLine(to: CGPoint(x: 5.5, y: 5))
        path.addArc(
            center: CGPoint(x: 8, y: 5), radius: 2.5, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false
        )
        path.addLine(to: CGPoint(x: 10.5, y: 7))
        return PixelShape(path: path, fill: nil, stroke: ink, lineWidth: 1.3)
    }
}
