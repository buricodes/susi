import AppKit
import LaunchKit
import SwiftUI

struct ItemPicture: View {
    let item: LibraryItem
    let kind: SteamArtwork.Kind
    var showsName = true

    var body: some View {
        switch item {
        case .game(let entry): CoverArt(entry: entry, kind: kind, iconSize: 56)
        case .notInstalled(let game):
            StoreCover(name: game.name, steamAppID: game.appID, kind: kind, showsName: showsName)
        case .epic(let game):
            StoreCover(name: game.title, remote: item.remotePicture(kind), kind: kind, showsName: showsName)
        }
    }
}

struct ArtHover: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    let isHovered: Bool
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .clipShape(shape)
            .overlay {
                shape.fill(.white.opacity(isHovered ? 0.1 : 0)).allowsHitTesting(false)
            }
            .backgroundPreferenceValue(LacksPicture.self) { lacksPicture in
                shape.fill(Glass.window.shadow(.drop(color: .black.opacity(0.35), radius: 8, y: 5)))
                    .opacity(lacksPicture ? 0 : 1)
            }
            .offset(y: isHovered && !reducesMotion ? -4 : 0)
            .animation(.easeOut(duration: 0.2), value: isHovered)
    }
}

struct CardActionButton: View {
    let action: ItemAction
    let name: String

    var body: some View {
        Button(action: action.perform) {
            Label(action.title, systemImage: action.symbol)
        }
        .buttonStyle(GlassButtonStyle(isPrimary: true, height: 32))
        .disabled(!action.isEnabled)
        .accessibilityLabel("\(action.title) \(name)")
    }
}

struct WideCard: View {
    static let cornerRadius: CGFloat = 12

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @State private var isPointedAt = false
    let item: LibraryItem

    private var isHovered: Bool {
        isPointedAt && !navigator.isScrolling
    }

    var body: some View {
        let actions = GameActions(model: model, navigator: navigator)
        let status = actions.status(of: item)
        let action = actions.mainAction(of: item)
        let download = model.download(of: item)
        VStack(alignment: .leading, spacing: 10) {
            Button {
                navigator.open(item)
            } label: {
                WidePicture(
                    isHovered: isHovered, glowID: item.id, glow: { await model.picture(.wide, of: item) },
                    picture: { ItemPicture(item: item, kind: .wide, showsName: false) })
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(item.name), \(status.title)")
            .overlay(alignment: .bottom) {
                if let fraction = download?.fraction, !isHovered {
                    DownloadBar(fraction: fraction).shadow(color: .black.opacity(0.5), radius: 3).padding(10)
                        .allowsHitTesting(false)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if isHovered || status.kind != .ready {
                    CardActionButton(action: action, name: item.name).padding(8).transition(.opacity)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                HStack(spacing: 6) {
                    if status.kind != .ready {
                        StatusDot(kind: status.kind, size: 6)
                    } else if let store = item.store {
                        StoreMark(store: store, size: 14)
                    }
                    Text(
                        status.kind == .ready && download == nil
                            ? item.store?.title ?? "Added by hand" : status.title
                    )
                    .monospacedDigit().lineLimit(1)
                }
                .font(.system(size: 12))
                .foregroundStyle(status.kind == .ready ? Glass.muted : Glass.colour(of: status.kind))
            }
            .accessibilityHidden(true)
        }
        .onHover { isPointedAt = $0 }
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .help(item.name)
    }
}

struct WidePicture<Picture: View>: View {
    let isHovered: Bool
    let glowID: String
    let glow: () async -> NSImage?
    @ViewBuilder let picture: Picture

    var body: some View {
        Color.clear.aspectRatio(16 / 9, contentMode: .fit)
            .overlay { picture }
            .modifier(ArtHover(isHovered: isHovered, cornerRadius: WideCard.cornerRadius))
            .background { SoftGlowView(id: glowID, picture: glow).opacity(isHovered ? 0.9 : 0.5) }
            .contentShape(Rectangle())
    }
}

struct FeatureRowLayout: Layout {
    static let wideShare: CGFloat = 1.38
    static let tallShare: CGFloat = 0.72
    static let itemCount = 4
    static let spacing: CGFloat = 14
    static let smallestWidth: CGFloat = 320

    static func frames(count: Int, width: CGFloat) -> [CGRect] {
        let gaps = spacing * CGFloat(itemCount - 1)
        let height = (max(width, smallestWidth) - gaps) / (wideShare + tallShare * CGFloat(itemCount - 1))
        var left: CGFloat = 0
        return (0..<count).map { index in
            let frame = CGRect(x: left, y: 0, width: height * (index == 0 ? wideShare : tallShare), height: height)
            left = frame.maxX + spacing
            return frame
        }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite && $0 > 0 ? $0 : nil } ?? Self.smallestWidth
        return CGSize(width: width, height: Self.frames(count: 1, width: width)[0].height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, frame) in zip(subviews, Self.frames(count: subviews.count, width: bounds.width)) {
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY),
                proposal: ProposedViewSize(width: frame.width, height: frame.height))
        }
    }
}

struct ReadyToInstallSection: View {
    @State private var page = 0
    let items: [LibraryItem]

    var body: some View {
        let shown = Paging.page(page, of: items, size: FeatureRowLayout.itemCount)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                CountedTitle(title: "Ready to install", count: items.count)
                Spacer()
                if items.count > FeatureRowLayout.itemCount {
                    PageArrow(symbol: "chevron.left", label: "Previous games") { page -= 1 }
                    PageArrow(symbol: "chevron.right", label: "More games") { page += 1 }
                }
            }
            FeatureRowLayout {
                ForEach(Array(shown.enumerated()), id: \.element.id) { index, item in
                    FeatureTile(item: item, kind: index == 0 ? .wide : .cover)
                }
            }
            .id(page)
            .transition(.opacity)
            .animation(.easeOut(duration: 0.25), value: page)
        }
    }
}

struct CountedTitle: View {
    let title: String
    let count: Int

    var body: some View {
        (Text(title) + Text("  \(count)").foregroundStyle(Glass.muted).fontWeight(.regular)).font(Glass.heading(19))
    }
}

struct PageArrow: View {
    let symbol: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 13, weight: .semibold)).frame(width: 36, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(QuietButtonStyle())
        .help(label)
        .accessibilityLabel(label)
    }
}

private struct FeatureTile: View {
    static let detailsDelay = Duration.milliseconds(120)

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @State private var isPointedAt = false
    @State private var blurb = GameBlurb()
    let item: LibraryItem
    let kind: SteamArtwork.Kind

    private var isHovered: Bool {
        isPointedAt && !navigator.isScrolling
    }

    var body: some View {
        Button {
            navigator.open(item)
        } label: {
            Color.clear.overlay { ItemPicture(item: item, kind: kind) }
                .overlay { FeatureDetails(item: item, blurb: blurb).opacity(isHovered ? 1 : 0) }
                .modifier(ArtHover(isHovered: isHovered, cornerRadius: 16))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.name)
        .overlay(alignment: .bottomLeading) {
            if isHovered {
                CardActionButton(
                    action: GameActions(model: model, navigator: navigator).mainAction(of: item), name: item.name
                )
                .padding(FeatureDetails.margin).transition(.opacity)
            }
        }
        .onHover { isPointedAt = $0 }
        .animation(.easeOut(duration: 0.18), value: isHovered)
        .task(id: isHovered) {
            guard isHovered, (try? await Task.sleep(for: Self.detailsDelay)) != nil else {
                return
            }
            let loaded = await model.blurb(of: item)
            withAnimation(.easeOut(duration: 0.18)) { blurb = loaded }
        }
    }
}

private struct FeatureDetails: View {
    static let margin: CGFloat = 14
    static let actionHeight: CGFloat = 32

    let item: LibraryItem
    let blurb: GameBlurb

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(item.name).font(.system(size: 15, weight: .semibold)).lineLimit(2)
            if let facts {
                Text(facts).font(.system(size: 12)).foregroundStyle(Glass.muted).lineLimit(1)
            }
            if let summary = blurb.summary, summary != item.name {
                Text(summary).font(.system(size: 12)).lineSpacing(2).lineLimit(4)
                    .foregroundStyle(Glass.ink.opacity(0.9)).layoutPriority(-1)
            }
        }
        .multilineTextAlignment(.leading)
        .padding(Self.margin)
        .padding(.bottom, Self.actionHeight + 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .background {
            LinearGradient(
                stops: [
                    .init(color: Glass.window.opacity(0.25), location: 0),
                    .init(color: Glass.window.opacity(0.82), location: 0.45),
                    .init(color: Glass.window.opacity(0.95), location: 1),
                ], startPoint: .top, endPoint: .bottom)
        }
        .accessibilityHidden(true)
    }

    private var facts: String? {
        if !blurb.genres.isEmpty {
            return blurb.genres.formatted(.list(type: .and, width: .narrow))
        }
        if case .epic(let game) = item {
            return game.developer
        }
        return nil
    }
}
