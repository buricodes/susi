import SwiftUI

extension PixelIcon {
    static let app = PixelIcon(
        size: 14,
        [
            .path("M2 3h12v8H2z", fill: teal, stroke: ink), .path("M4 5h8v4H4z", fill: Color(hex: 0x9FD3C7)),
            .path("M5 12h6v2H5z", fill: Retro.face, stroke: ink),
        ])
    static let close = PixelIcon(size: 12, [.path("M4 4l8 8M12 4l-8 8", stroke: ink, width: 2)])
    static let closeLight = PixelIcon(size: 12, [.path("M4 4l8 8M12 4l-8 8", stroke: Retro.headerText, width: 2)])
    static let add = PixelIcon([
        .path("M1.5 1.5h13v13h-13z", fill: teal, stroke: ink), .path("M8 4v8M4 8h8", stroke: white, width: 2),
    ])
    static let play = PixelIcon(size: 14, [.path("M4 2.5v11L13.5 8z", fill: white)])
    static let stop = PixelIcon(size: 14, [.path("M3 3h10v10H3z", fill: red, stroke: ink)])
    static let download = PixelIcon([
        .path("M6 1.5h4v6h3L8 12.5 3 7.5h3z", fill: teal, stroke: ink), .path("M2 14h12", stroke: ink, width: 1.5),
    ])
    static let refresh = PixelIcon(
        size: 12,
        [
            .arc(
                CGPoint(x: 8, y: 8), radius: 5, degrees: 0...315, stroke: Retro.headerText,
                width: 1.6),
            .path("M10 2h3.5v3.5", stroke: Retro.headerText, width: 1.6),
        ])
    static let steam = PixelIcon([
        .circle(CGPoint(x: 8, y: 8), radius: 7, fill: ink, stroke: ink),
        .circle(CGPoint(x: 10.5, y: 6.5), radius: 2, fill: Retro.headerText),
        .path("M2.5 9l4 1.6", stroke: Retro.headerText, width: 1.5),
        .circle(CGPoint(x: 6, y: 11), radius: 1.5, fill: Retro.headerText),
    ])
    static let gear = PixelIcon([
        .path(
            "M7 1h2l.4 2 1.6.7 1.7-1.2 1.4 1.4-1.2 1.7.7 1.6 2 .4v2l-2 .4-.7 1.6 1.2 1.7-1.4 1.4-1.7-1.2-1.6.7"
                + "L9 15H7l-.4-2-1.6-.7-1.7 1.2-1.4-1.4 1.2-1.7L2.4 9 .5 8.6v-2L2.4 6l.7-1.6L1.9 2.7l1.4-1.4 1.7 1.2"
                + "L6.6 1.9z", fill: Color(hex: 0xA9A493), stroke: ink),
        .path("M6 6h4v4H6z", fill: Retro.face, stroke: ink),
    ])
    static let folder = PixelIcon([
        .path("M1.5 3.5h5l1.5 1.5h6.5v8.5h-13z", fill: amber, stroke: Color(hex: 0x6B4E10)),
        .path("M1.5 6.5h13", stroke: Color(hex: 0xF6D98A)),
    ])
    static let grid = PixelIcon([.path("M2 2h5v5H2zM9 2h5v5H9zM2 9h5v5H2zM9 9h5v5H9z", fill: blue, stroke: ink)])
    static let list = PixelIcon([
        .path("M2 3h2v2H2zM2 7h2v2H2zM2 11h2v2H2z", fill: blue), .path("M6 4h8M6 8h8M6 12h8", stroke: ink, width: 1.5),
    ])
    static let dropDown = PixelIcon(size: 10, [.path("M4 6h8L8 10.5z", fill: ink)])
    static let search = PixelIcon(
        size: 14,
        [
            .circle(CGPoint(x: 6.5, y: 6.5), radius: 4.5, fill: Color(hex: 0xCFE6F2), stroke: ink, width: 1.5),
            .path("M10 10l4 4", stroke: ink, width: 2),
        ])
    static let library = PixelIcon([
        .path("M1.5 2.5h3v11h-3z", fill: red, stroke: ink), .path("M5.5 2.5h3v11h-3z", fill: blue, stroke: ink),
        .path("M10 3.5l2.8-.8 2.4 10-2.8.8z", fill: green, stroke: ink),
    ])
    static let chip = PixelIcon([
        .path("M4 4h8v8H4z", fill: Retro.shadow, stroke: ink), .path("M6 6h4v4H6z", fill: teal),
        .path(
            "M6 1.5v2.5M10 1.5v2.5M6 12v2.5M10 12v2.5M1.5 6H4M1.5 10H4M12 6h2.5M12 10h2.5", stroke: Retro.disabled,
            width: 1.2),
    ])
    static let diagnostics = PixelIcon([
        .path("M1.5 2.5h13v9h-13z", fill: Retro.field, stroke: ink),
        .path("M3 7h2.5l1.5-3 2 6 1.5-3H13", stroke: red, width: 1.3), .path("M5 13.5h6", stroke: ink, width: 1.5),
    ])
}
