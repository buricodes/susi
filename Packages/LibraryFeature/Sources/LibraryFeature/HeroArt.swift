import AppKit
import CoreImage
import LaunchKit
import SwiftUI

struct HeroArt {
    static let glowWidth: CGFloat = 160
    static let glowBlur: CGFloat = 14
    static let glowSaturation: CGFloat = 1.35

    let picture: NSImage
    let cutout: CharacterCutout?
    let glow: NSImage?

    static func make(from picture: NSImage) async -> HeroArt {
        guard let image = picture.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return HeroArt(picture: picture, cutout: nil, glow: nil)
        }
        let (cutout, glow) = await Task.detached { (CharacterCutout.find(in: image), Self.glow(of: image)) }.value
        return HeroArt(
            picture: NSImage(cgImage: image, size: CGSize(width: image.width, height: image.height)), cutout: cutout,
            glow: glow.map { NSImage(cgImage: $0, size: .zero) })
    }

    private static func glow(of image: CGImage) -> CGImage? {
        let scale = glowWidth / CGFloat(max(image.width, 1))
        let small = CIImage(cgImage: image).transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let soft = small.clampedToExtent().applyingGaussianBlur(sigma: glowBlur)
            .applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: glowSaturation])
        return CIContext().createCGImage(soft, from: small.extent.integral)
    }
}

@MainActor
private enum LoadedHeroArt {
    static let limit = 10
    static var art: [String: HeroArt] = [:]

    static func remember(_ new: HeroArt, for key: String) {
        if art.count >= limit {
            art.removeAll()
        }
        art[key] = new
    }
}

extension AppModel {
    func picture(_ kind: SteamArtwork.Kind, of item: LibraryItem) async -> NSImage? {
        if let appID = item.pictureAppID(kind), let image = await storeImage(kind, appID: appID, remote: nil) {
            return image
        }
        guard let remote = item.remotePicture(kind) else {
            return nil
        }
        return await storeImage(kind, appID: nil, remote: remote)
    }

    func heroArt(of item: LibraryItem) async -> HeroArt? {
        if let ready = LoadedHeroArt.art[item.id] {
            return ready
        }
        guard let picture = await picture(.hero, of: item) else {
            return nil
        }
        let art = await HeroArt.make(from: picture)
        LoadedHeroArt.remember(art, for: item.id)
        return art
    }
}

struct RisingPicture<Shade: View>: View {
    let art: HeroArt?
    let isWaiting: Bool
    var rise: CGFloat = 0
    var cornerRadius: CGFloat = 0
    var notch = CGSize.zero
    @ViewBuilder let shade: Shade

    var body: some View {
        GeometryReader { geometry in
            let card = geometry.size
            ZStack(alignment: .topLeading) {
                if art == nil {
                    LoadingGlass(isMoving: isWaiting).clipShape(
                        RisenShape(rise: 0, cornerRadius: cornerRadius, notch: notch))
                }
                if let art {
                    let placement = HeroPlacement(
                        picture: art.picture.size, character: art.cutout?.outline, card: card, rise: rise,
                        leading: notch.width)
                    layer(Image(nsImage: art.picture), in: card, placement: placement, rise: 0)
                    shade.clipShape(RisenShape(rise: 0, cornerRadius: cornerRadius, notch: notch))
                    if let cutout = art.cutout, cutout.outline.isSingleCharacter {
                        layer(
                            Image(decorative: cutout.image, scale: 1), in: card, placement: placement,
                            rise: placement.rise)
                    }
                }
            }
            .frame(width: card.width, height: card.height)
        }
        .accessibilityHidden(true)
    }

    private func layer(_ image: Image, in card: CGSize, placement: HeroPlacement, rise: CGFloat) -> some View {
        image.resizable().interpolation(.high)
            .frame(width: placement.frame.width, height: placement.frame.height)
            .offset(x: placement.frame.minX, y: placement.frame.minY)
            .frame(width: card.width, height: card.height, alignment: .topLeading)
            .clipShape(RisenShape(rise: rise, cornerRadius: cornerRadius, notch: notch))
            .allowsHitTesting(false)
    }
}

struct RisenShape: Shape {
    let rise: CGFloat
    let cornerRadius: CGFloat
    var notch = CGSize.zero

    func path(in rect: CGRect) -> Path {
        guard notch != .zero else {
            return whole(in: rect)
        }
        guard rise > 0 else {
            return NotchedRectangle(notch: notch, cornerRadius: cornerRadius).path(in: rect)
        }
        let corner = CGRect(x: rect.minX, y: rect.minY - rise, width: notch.width, height: notch.height + rise)
        return whole(in: rect).subtracting(Path(corner))
    }

    private func whole(in rect: CGRect) -> Path {
        let raised = CGRect(x: rect.minX, y: rect.minY - rise, width: rect.width, height: rect.height + rise)
        let top = rise > 0 ? 0 : cornerRadius
        return UnevenRoundedRectangle(
            topLeadingRadius: top, bottomLeadingRadius: cornerRadius, bottomTrailingRadius: cornerRadius,
            topTrailingRadius: top, style: .continuous
        )
        .path(in: raised)
    }
}

struct HeroGlow: View {
    let art: HeroArt?
    var shade = 0.0

    var body: some View {
        Color.clear
            .overlay {
                if let glow = art?.glow {
                    Image(nsImage: glow).resizable().interpolation(.high).scaledToFill()
                        .overlay(Glass.window.opacity(shade))
                }
            }
            .clipped()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
