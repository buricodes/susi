import AppKit
import Foundation

let canvasInset = 100.0 / 1024.0
let cornerRadius = 185.0 / 824.0
let logoCropFraction = 0.66
let iconSizes: [(name: String, pixels: Int)] = [
    ("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64), ("128x128", 128), ("128x128@2x", 256),
    ("256x256", 256), ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024),
]

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(64)
}

func renderIcon(_ logo: CGImage, pixels: Int) -> Data? {
    let size = CGFloat(pixels)
    guard
        let context = CGContext(
            data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else {
        return nil
    }
    let shape = CGRect(x: 0, y: 0, width: size, height: size).insetBy(dx: size * canvasInset, dy: size * canvasInset)
    let radius = shape.width * cornerRadius
    context.addPath(CGPath(roundedRect: shape, cornerWidth: radius, cornerHeight: radius, transform: nil))
    context.clip()
    context.interpolationQuality = .high
    context.draw(logo, in: shape)
    guard let image = context.makeImage() else {
        return nil
    }
    return NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
}

let arguments = CommandLine.arguments
guard arguments.count == 3 else {
    fail("Usage: make-app-icon.swift <square logo png> <output icns>")
}
guard let source = NSImage(contentsOfFile: arguments[1])?.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    fail("Cannot read \(arguments[1])")
}
let side = Double(min(source.width, source.height)) * logoCropFraction
let crop = CGRect(
    x: (Double(source.width) - side) / 2, y: (Double(source.height) - side) / 2, width: side, height: side)
guard let logo = source.cropping(to: crop) else {
    fail("Cannot crop \(arguments[1])")
}
let iconset = FileManager.default.temporaryDirectory.appending(path: "AppIcon-\(UUID().uuidString).iconset")
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: iconset) }
for icon in iconSizes {
    guard let png = renderIcon(logo, pixels: icon.pixels) else {
        fail("Cannot render \(icon.name)")
    }
    try png.write(to: iconset.appending(path: "icon_\(icon.name).png"))
}
let iconutil = Process()
iconutil.executableURL = URL(filePath: "/usr/bin/iconutil")
iconutil.arguments = ["--convert", "icns", "--output", arguments[2], iconset.path]
try iconutil.run()
iconutil.waitUntilExit()
exit(iconutil.terminationStatus)
