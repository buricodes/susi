import CoreModels
import LaunchKit
import SwiftUI

struct LibraryHero: View {
    static let interval = Duration.seconds(6)
    static let height: CGFloat = 372
    static let rise: CGFloat = 36
    static let panelWidth: CGFloat = 250
    static let screenshotHeight: CGFloat = 72
    static let widestNotch: CGFloat = 252
    static let notchShare: CGFloat = 0.36
    static let notchHeight: CGFloat = 52
    static let notchGap: CGFloat = 12

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let items: [LibraryItem]
    @Binding var art: HeroArt?
    @State private var selectedID: String?
    @State private var logo: NSImage?
    @State private var blurb = GameBlurb()
    @State private var pictureWidth: CGFloat = 0
    @State private var isReading = false
    @State private var hasLoaded = false

    var body: some View {
        if items.isEmpty {
            Color.clear.frame(height: SearchDropdown.height).overlay(alignment: .topLeading) { search }
        } else {
            content.padding(.top, Self.rise - Glass.pageInsets.top / 2)
        }
    }

    private var notch: CGSize {
        let width = items.isEmpty ? Self.widestNotch : min(Self.widestNotch, pictureWidth * Self.notchShare)
        return CGSize(width: width, height: Self.notchHeight)
    }

    private var search: some View {
        SearchDropdown().frame(width: max(notch.width - Self.notchGap, 0), alignment: .topLeading)
            .tourTarget(.search)
    }

    @ViewBuilder
    private var content: some View {
        if let current = Showcase.selected(selectedID, in: items) {
            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    picture(of: current)
                        .onGeometryChange(for: CGFloat.self) {
                            $0.size.width
                        } action: {
                            pictureWidth = $0
                        }
                        .overlay(alignment: .topLeading) {
                            search
                        }
                        .zIndex(1)
                    side(of: current).frame(width: Self.panelWidth).onHover { isReading = $0 }
                }
                .frame(height: Self.height)
                .zIndex(1)
                if items.count > 1 {
                    pager(current)
                }
            }
            .task(id: current.id) { await show(current) }
            .task(id: "\(current.id)\(isPaused)") { await advance(from: current) }
        }
    }

    private var isPaused: Bool {
        isReading || navigator.isScrolling || items.count < 2
    }

    private func advance(from current: LibraryItem) async {
        guard !isPaused, let next = Showcase.wrapping(from: current.id, in: items, step: 1) else {
            return
        }
        _ = await model.heroArt(of: next)
        guard (try? await Task.sleep(for: Self.interval)) != nil else {
            return
        }
        selectedID = next.id
    }

    private func show(_ item: LibraryItem) async {
        async let newArt = model.heroArt(of: item)
        async let newLogo = model.picture(.logo, of: item)
        async let newBlurb = model.blurb(of: item)
        let loaded = await (newArt, newLogo, newBlurb)
        guard !Task.isCancelled else {
            return
        }
        withAnimation(.easeInOut(duration: 0.35)) {
            (art, logo, blurb) = loaded
            hasLoaded = true
        }
    }

    private func picture(of item: LibraryItem) -> some View {
        RisingPicture(
            art: art, isWaiting: !hasLoaded, rise: Self.rise, cornerRadius: Glass.cornerRadius,
            notch: notch
        ) {
            LinearGradient(colors: [Glass.window.opacity(0.6), .clear], startPoint: .bottom, endPoint: .center)
        }
        .overlay(alignment: .bottomLeading) {
            GameLogo(image: logo, name: item.name).padding(24)
        }
        .contentShape(Rectangle())
        .onTapGesture { navigator.open(item) }
    }

    private func side(of item: LibraryItem) -> some View {
        VStack(spacing: 14) {
            HeroPanel(item: item, blurb: blurb)
                .background { HeroGlow(art: art, shade: 0.5) }
                .background(Glass.raised)
                .clipShape(RoundedRectangle(cornerRadius: Glass.cornerRadius, style: .continuous))
            if !hasLoaded {
                HStack(spacing: Screenshots.spacing) {
                    ForEach(0..<2, id: \.self) { _ in
                        LoadingGlass().clipShape(Screenshots.shape)
                    }
                }
                .frame(height: Self.screenshotHeight)
            } else if !blurb.screenshots.isEmpty {
                Screenshots(addresses: blurb.screenshots.prefix(2).map(\.thumbnail), name: item.name)
                    .frame(height: Self.screenshotHeight)
            }
        }
    }

    private func pager(_ current: LibraryItem) -> some View {
        HStack(spacing: 4) {
            PageArrow(symbol: "chevron.left", label: "Previous game") { step(-1, from: current) }
            dots(current)
            PageArrow(symbol: "chevron.right", label: "Next game") { step(1, from: current) }
        }
    }

    private func step(_ amount: Int, from current: LibraryItem) {
        selectedID = Showcase.wrapping(from: current.id, in: items, step: amount)?.id
    }

    private func dots(_ current: LibraryItem) -> some View {
        HStack(spacing: 0) {
            ForEach(items) { item in
                let isOn = item.id == current.id
                Button {
                    selectedID = item.id
                } label: {
                    Capsule().fill(isOn ? Glass.ink : Glass.faint).frame(width: isOn ? 30 : 7, height: 7)
                        .padding(.horizontal, 8).padding(.vertical, 14).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(item.name)
                .accessibilityLabel("Show \(item.name)")
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .animation(Glass.motion, value: current.id)
    }
}

private struct HeroPanel: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let item: LibraryItem
    let blurb: GameBlurb

    var body: some View {
        let actions = GameActions(model: model, navigator: navigator)
        let status = actions.status(of: item)
        VStack(alignment: .leading, spacing: 8) {
            Text(item.name).font(Glass.heading(20)).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            if !blurb.genres.isEmpty {
                Text(blurb.genres.formatted(.list(type: .and, width: .narrow))).font(.system(size: 12))
                    .foregroundStyle(Glass.muted).lineLimit(1)
            }
            if let summary = blurb.summary {
                Text(summary).lineSpacing(2).foregroundStyle(Glass.ink.opacity(0.9)).layoutPriority(-1)
            }
            Spacer(minLength: 0)
            HStack(spacing: 8) {
                if let store = item.store {
                    StoreMark(store: store, size: 18)
                }
                Text(status.title).foregroundStyle(Glass.colour(of: status.kind)).lineLimit(1)
                Spacer(minLength: 8)
                if let run = goodRun {
                    Text("\(run.minutes) min").fontWeight(.semibold).help("Length of the last good run")
                }
            }
            HStack(spacing: 14) {
                MainActionButton(action: actions.mainAction(of: item), height: 42)
                Button("Game Page") { navigator.open(item) }.buttonStyle(QuietButtonStyle())
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var goodRun: GoodRun? {
        if case .game(let entry) = item { entry.goodRun } else { nil }
    }
}

struct MainActionButton: View {
    let action: ItemAction
    var height: CGFloat = 44

    var body: some View {
        Button(action: action.perform) {
            Label(action.title, systemImage: action.symbol)
        }
        .buttonStyle(GlassButtonStyle(isPrimary: true, height: height))
        .disabled(!action.isEnabled)
    }
}

struct GameLogo: View {
    static let limit = CGSize(width: 260, height: 116)

    let image: NSImage?
    let name: String
    var showsName = false

    static func size(of picture: CGSize) -> CGSize {
        let scale = min(limit.width / max(picture.width, 1), limit.height / max(picture.height, 1))
        return CGSize(width: picture.width * scale, height: picture.height * scale)
    }

    var body: some View {
        if let image {
            Image(nsImage: image).resizable().interpolation(.high).scaledToFit()
                .frame(width: Self.size(of: image.size).width, height: Self.size(of: image.size).height)
                .shadow(color: .black.opacity(0.35), radius: 12, y: 4)
                .accessibilityLabel(name)
        } else if showsName {
            Text(name).font(.system(size: 44, weight: .bold)).lineLimit(2).minimumScaleFactor(0.6)
        }
    }
}

struct GenreTags: View {
    let genres: [String]

    var body: some View {
        HStack(spacing: 8) {
            ForEach(genres.prefix(3), id: \.self) { genre in
                Text(genre).font(.system(size: 12, weight: .medium)).padding(.horizontal, 14).frame(height: 28)
                    .background(Glass.window.opacity(0.6), in: Capsule())
            }
        }
    }
}

struct Screenshots: View {
    static let spacing: CGFloat = 12
    static let cornerRadius: CGFloat = 12
    static let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

    let addresses: [URL]
    let name: String

    var body: some View {
        HStack(spacing: Self.spacing) {
            ForEach(addresses, id: \.self) { address in
                Color.clear.overlay { RemoteImage(address: address) }
                    .clipShape(Self.shape)
                    .accessibilityElement()
                    .accessibilityLabel("Screenshot of \(name)")
                    .accessibilityAddTraits(.isImage)
            }
        }
    }
}
