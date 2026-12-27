import AppKit
import Testing

@testable import LibraryFeature

struct SoftGlowTests {
    @Test func glowIsSmallAndFadesOutAroundThePicture() throws {
        let context = try #require(
            CGContext(
                data: nil, width: 640, height: 360, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(red: 0.8, green: 0.2, blue: 0.2, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 640, height: 360))

        let picture = try #require(context.makeImage())
        let soft = try #require(SoftGlow.make(from: picture))
        let glow = NSBitmapImageRep(cgImage: soft)

        #expect(glow.pixelsWide == Int(SoftGlow.width + SoftGlow.margin * 2))
        #expect(try #require(glow.colorAt(x: 0, y: 0)).alphaComponent < 0.05)
        #expect(try #require(glow.colorAt(x: glow.pixelsWide / 2, y: glow.pixelsHigh / 2)).alphaComponent > 0.95)
    }
}
