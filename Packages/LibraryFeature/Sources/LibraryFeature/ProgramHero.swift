import AppKit
import LaunchKit
import SwiftUI

enum ProgramHeroSize {
    static let height: CGFloat = 372
    static let textWidth: CGFloat = 380
    static let nameWidth: CGFloat = 320
    static let icon: CGFloat = 220
    static let title = Font.system(size: 40, weight: .bold)
}

extension EdgeInsets {
    var belowHero: EdgeInsets {
        EdgeInsets(top: 0, leading: leading, bottom: bottom, trailing: trailing)
    }
}

struct ProgramHero<Details: View, Picture: View, Glow: View>: View {
    var showsBack = true
    @ViewBuilder let details: Details
    @ViewBuilder let picture: Picture
    @ViewBuilder let glow: Glow

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            details.frame(maxWidth: ProgramHeroSize.textWidth, alignment: .leading)
            Spacer(minLength: 0)
            picture
        }
        .padding(.leading, Glass.pageInsets.leading)
        .padding(.trailing, Glass.pageInsets.trailing)
        .padding(.bottom, 28)
        .frame(maxWidth: .infinity, minHeight: ProgramHeroSize.height, alignment: .bottom)
        .background { glow.mask { fade }.accessibilityHidden(true).allowsHitTesting(false) }
        .overlay(alignment: .topLeading) {
            if showsBack {
                BackButton().padding(Glass.pageInsets)
            }
        }
    }

    private var fade: some View {
        LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: UnitPoint(x: 0.6, y: 0.5))
            .mask {
                LinearGradient(
                    stops: [.init(color: .black, location: 0.35), .init(color: .clear, location: 1)],
                    startPoint: .top, endPoint: .bottom)
            }
    }
}

enum ProgramArt {
    static let smallestLargeIcon: CGFloat = 128

    case loading
    case icon(NSImage)
    case pane(Image)

    init(icon: NSImage?) {
        if let icon, icon.size.width >= Self.smallestLargeIcon {
            self = .icon(icon)
        } else {
            self = .pane(icon.map { Image(nsImage: $0) } ?? Image(systemName: GlassIcon.setup.symbol))
        }
    }
}

struct ProgramPicture: View {
    let program: URL
    @State private var art = ProgramArt.loading

    var body: some View {
        Group {
            switch art {
            case .loading:
                Color.clear.frame(width: ProgramHeroSize.icon, height: ProgramHeroSize.icon)
            case .icon(let icon):
                Image(nsImage: icon).resizable().interpolation(.high).scaledToFit()
                    .frame(width: ProgramHeroSize.icon, height: ProgramHeroSize.icon)
                    .shadow(color: .black.opacity(0.42), radius: 22, y: 16)
                    .padding(.trailing, 14)
            case .pane(let mark):
                WindowArt(isClosed: true, mark: mark).foregroundStyle(Color(hex: 0x2358E6))
            }
        }
        .task(id: program) { art = ProgramArt(icon: await LoadedImages.programIcon(of: program)) }
        .accessibilityHidden(true)
    }
}

struct ProgramGlow: View {
    let program: URL
    @State private var art = ProgramArt.loading

    var body: some View {
        Group {
            switch art {
            case .loading: Color.clear
            case .icon(let icon): iconGlow(icon)
            case .pane: WindowGlow()
            }
        }
        .task(id: program) { art = ProgramArt(icon: await LoadedImages.programIcon(of: program)) }
    }

    private func iconGlow(_ icon: NSImage) -> some View {
        GeometryReader { geometry in
            SoftGlowView(id: "program-\(program.path)") { icon }
                .frame(width: 620, height: 620)
                .opacity(0.6)
                .position(x: geometry.size.width - 150, y: geometry.size.height * 0.42)
        }
        .clipped()
    }
}

struct WindowGlow: View {
    var body: some View {
        ZStack {
            light(0x4084FF, 0.7, at: UnitPoint(x: 0.8, y: 0.26), radius: 330)
            light(0x625CF0, 0.42, at: UnitPoint(x: 0.56, y: 0.44), radius: 260)
            light(0x24CEE2, 0.4, at: UnitPoint(x: 0.98, y: 0.74), radius: 240)
        }
    }

    private func light(_ hex: UInt32, _ strength: Double, at centre: UnitPoint, radius: CGFloat) -> some View {
        RadialGradient(
            colors: [Color(hex: hex).opacity(strength), .clear], center: centre, startRadius: 0, endRadius: radius)
    }
}
