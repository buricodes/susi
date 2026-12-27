import AppKit
import CoreImage
import LaunchKit
import SwiftUI

enum SoftGlow {
    static let width: CGFloat = 96
    static let blur: CGFloat = 5
    static let margin: CGFloat = 14
    static let saturation: CGFloat = 1.6

    static var spread: CGFloat {
        margin / width
    }

    static func make(from image: CGImage) -> CGImage? {
        let scale = width / CGFloat(max(image.width, 1))
        let small = CIImage(cgImage: image).transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let area = small.extent.insetBy(dx: -margin, dy: -margin).integral
        let soft = small.applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: saturation])
            .applyingGaussianBlur(sigma: blur)
        return CIContext().createCGImage(soft, from: area)
    }
}

@MainActor
private enum LoadedGlows {
    static var glows: [String: NSImage] = [:]
}

extension AppModel {
    func glow(id: String, picture: () async -> NSImage?) async -> NSImage? {
        if let ready = LoadedGlows.glows[id] {
            return ready
        }
        guard let image = await picture()?.cgImage(forProposedRect: nil, context: nil, hints: nil),
            let soft = await Task.detached(operation: { SoftGlow.make(from: image) }).value
        else {
            return nil
        }
        let glow = NSImage(cgImage: soft, size: .zero)
        LoadedGlows.glows[id] = glow
        return glow
    }
}

struct SoftGlowView: View {
    @Environment(AppModel.self) private var model
    let id: String
    let picture: () async -> NSImage?
    @State private var glow: NSImage?

    var body: some View {
        GeometryReader { geometry in
            if let glow {
                let spread = geometry.size.width * SoftGlow.spread
                Image(nsImage: glow).resizable()
                    .frame(width: geometry.size.width + spread * 2, height: geometry.size.height + spread * 2)
                    .offset(x: -spread, y: -spread)
            }
        }
        .allowsHitTesting(false)
        .task(id: id) {
            let ready = await model.glow(id: id, picture: picture)
            withAnimation(.easeOut(duration: 0.3)) { glow = ready }
        }
    }
}
