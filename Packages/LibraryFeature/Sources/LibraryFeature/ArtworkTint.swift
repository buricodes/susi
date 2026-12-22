import AppKit
import CoreImage

enum ArtworkTint {
    static let brightness: CGFloat = 0.72
    static let minimumSaturation: CGFloat = 0.55
    static let greyLimit: CGFloat = 0.08

    static func colour(of image: NSImage) -> NSColor? {
        image.cgImage(forProposedRect: nil, context: nil, hints: nil).flatMap(colour)
    }

    static func colour(of image: CGImage) -> NSColor? {
        let input = CIImage(cgImage: image)
        guard
            let output = CIFilter(
                name: "CIAreaAverage",
                parameters: [kCIInputImageKey: input, kCIInputExtentKey: CIVector(cgRect: input.extent)]
            )?.outputImage
        else {
            return nil
        }
        var pixel = [UInt8](repeating: 0, count: 4)
        CIContext(options: [.workingColorSpace: NSNull()]).render(
            output, toBitmap: &pixel, rowBytes: 4, bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBA8,
            colorSpace: nil)
        let average = NSColor(
            srgbRed: CGFloat(pixel[0]) / 255, green: CGFloat(pixel[1]) / 255, blue: CGFloat(pixel[2]) / 255, alpha: 1)
        return vivid(average)
    }

    static func vivid(_ colour: NSColor) -> NSColor {
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var value: CGFloat = 0
        var alpha: CGFloat = 0
        colour.usingColorSpace(.sRGB)?.getHue(&hue, saturation: &saturation, brightness: &value, alpha: &alpha)
        let boosted = saturation < greyLimit ? saturation : max(saturation, minimumSaturation)
        return NSColor(hue: hue, saturation: boosted, brightness: brightness, alpha: 1)
    }
}
