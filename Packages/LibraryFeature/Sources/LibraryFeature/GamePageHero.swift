import CoreModels
import LaunchKit
import SwiftUI

enum GamePageHeroSize {
    static let height: CGFloat = 500
    static let textWidth: CGFloat = 340
    static let troubleWidth: CGFloat = 460
    static let textShadeFade: CGFloat = 130
    static let screenshotSize = CGSize(width: 168, height: 96)
    static let screenshotCount = 3
    static let swap = Animation.easeOut(duration: 0.25)
}

struct GamePageHero<Top: View>: View {
    private typealias Size = GamePageHeroSize

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let item: LibraryItem
    let height: CGFloat
    @ViewBuilder let top: Top
    @State private var art: HeroArt?
    @State private var logo: NSImage?
    @State private var blurb = GameBlurb()
    @State private var hasLoaded = false
    @State private var chosen: SteamScreenshot?
    @State private var closeUp: CloseUp?

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            background
            HStack(alignment: .bottom, spacing: 24) {
                details.frame(maxWidth: textWidth, alignment: .leading)
                Spacer(minLength: 0)
                if !blurb.screenshots.isEmpty {
                    ViewThatFits(in: .horizontal) {
                        ForEach((1...Size.screenshotCount).reversed(), id: \.self) { count in
                            screenshots(count)
                        }
                        Color.clear.frame(width: 0, height: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .padding(.horizontal, Glass.pageInsets.leading)
            .padding(.trailing, Glass.pageInsets.trailing - Glass.pageInsets.leading)
            .padding(.bottom, 24)
        }
        .frame(height: height)
        .overlay(alignment: .topLeading) { top.padding(Glass.pageInsets) }
        .task(id: item.id) { await load() }
        .task(id: chosen) { await showChosen() }
    }

    private var trouble: GameTrouble? {
        item.gameID.flatMap(model.trouble(of:))
    }

    private var textWidth: CGFloat {
        trouble == nil ? Size.textWidth : Size.troubleWidth
    }

    private var background: some View {
        ZStack {
            picture(art)
            if let closeUp {
                picture(closeUp.art).id(closeUp.screenshot).transition(.opacity)
            }
        }
        .overlay(alignment: .leading) {
            LinearGradient(
                stops: [
                    .init(color: Glass.window.opacity(0.75), location: 0),
                    .init(color: Glass.window.opacity(0.65), location: 0.6),
                    .init(color: Glass.window.opacity(0), location: 1),
                ], startPoint: .leading, endPoint: .trailing
            )
            .frame(width: textWidth + Size.textShadeFade)
        }
        .mask {
            LinearGradient(
                stops: [
                    .init(color: .black, location: 0), .init(color: .black, location: 0.55),
                    .init(color: .clear, location: 1),
                ], startPoint: .top, endPoint: .bottom)
        }
    }

    private func picture(_ art: HeroArt?) -> some View {
        RisingPicture(art: art, isWaiting: !hasLoaded) {
            LinearGradient(
                stops: [
                    .init(color: Glass.window.opacity(0.88), location: 0),
                    .init(color: Glass.window.opacity(0.55), location: 0.4),
                    .init(color: Glass.window.opacity(0), location: 0.72),
                ], startPoint: .leading, endPoint: .trailing)
        }
    }

    private var details: some View {
        let actions = GameActions(model: model, navigator: navigator)
        let status = actions.status(of: item)
        return VStack(alignment: .leading, spacing: 16) {
            if trouble == nil {
                GenreTags(genres: blurb.genres)
            }
            GameLogo(image: logo, name: item.name, showsName: hasLoaded)
            if let trouble, let game = item.gameID {
                TroubleSummary(item: item, game: game, trouble: trouble).tourTarget(.trouble)
            } else {
                summaryAndActions(actions, status: status)
            }
        }
    }

    @ViewBuilder
    private func summaryAndActions(
        _ actions: GameActions, status: (title: String, kind: GameActivity.Kind)
    ) -> some View {
        if let summary = blurb.summary {
            Text(summary).font(.system(size: 14)).lineSpacing(3).lineLimit(4)
                .foregroundStyle(Glass.ink.opacity(0.9))
        }
        HStack(spacing: 8) {
            if let store = item.store {
                StoreMark(store: store, size: 18)
                Text(store.title)
            }
            StatusDot(kind: status.kind)
            Text(status.title).foregroundStyle(Glass.colour(of: status.kind))
        }
        MainActionButton(action: actions.mainAction(of: item)).keyboardShortcut("r").tourTarget(.play)
    }

    private func screenshots(_ count: Int) -> some View {
        let shown = Array(blurb.screenshots.prefix(count))
        return ScreenshotPicker(screenshots: shown, name: item.name, original: art, chosen: $chosen)
            .frame(
                width: Size.screenshotSize.width * CGFloat(shown.count) + 12 * CGFloat(max(shown.count - 1, 0)),
                height: Size.screenshotSize.height
            )
    }

    private func showChosen() async {
        guard let chosen else {
            withAnimation(Size.swap) { closeUp = nil }
            return
        }
        for address in [chosen.thumbnail, chosen.full] {
            let image = await LoadedImages.image(for: address) { await StoreArtwork.download(address) }
            guard !Task.isCancelled else {
                return
            }
            if let image {
                withAnimation(Size.swap) {
                    closeUp = CloseUp(screenshot: chosen, art: HeroArt(picture: image, cutout: nil, glow: nil))
                }
            }
        }
    }

    private func load() async {
        async let newArt = model.heroArt(of: item)
        async let newLogo = model.picture(.logo, of: item)
        async let newBlurb = model.blurb(of: item)
        let loaded = await (newArt, newLogo, newBlurb)
        guard !Task.isCancelled else {
            return
        }
        withAnimation(.easeOut(duration: 0.3)) {
            (art, logo, blurb) = loaded
            hasLoaded = true
            chosen = nil
        }
    }
}

private struct TroubleSummary: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let item: LibraryItem
    let game: GameID
    let trouble: GameTrouble

    var body: some View {
        let action = GameActions(model: model, navigator: navigator).mainAction(of: item)
        let isRetry = action.title == GameActions.anotherSetupTitle
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                StatusDot(kind: trouble.kind)
                Text(trouble.title).font(.system(size: 14, weight: .medium))
            }
            Text(trouble.advice).font(.system(size: 15)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 20) {
                MainActionButton(action: action).keyboardShortcut("r")
                if !isRetry, case .game = item, model.canTryAnotherSetup(game) {
                    Button(GameActions.anotherSetupTitle) { model.tryAnotherSetup(for: game) }
                }
                Button("Ask AI…") { navigator.dialog = .ask(game) }
                Button("Report a Problem…") { navigator.dialog = .report(game) }
            }
            .buttonStyle(QuietButtonStyle())
            .padding(.top, 6)
        }
    }
}

private struct CloseUp {
    let screenshot: SteamScreenshot
    let art: HeroArt
}

private struct ScreenshotPicker: View {
    let screenshots: [SteamScreenshot]
    let name: String
    let original: HeroArt?
    @Binding var chosen: SteamScreenshot?

    var body: some View {
        HStack(spacing: Screenshots.spacing) {
            ForEach(screenshots, id: \.self) { screenshot in
                ScreenshotButton(
                    screenshot: screenshot, name: name, original: original, isChosen: chosen == screenshot
                ) {
                    chosen = chosen == screenshot ? nil : screenshot
                }
            }
        }
    }
}

private struct ScreenshotButton: View {
    let screenshot: SteamScreenshot
    let name: String
    let original: HeroArt?
    let isChosen: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Color.clear
                .overlay { RemoteImage(address: screenshot.thumbnail) }
                .overlay {
                    if isChosen, let original {
                        RisingPicture(art: original, isWaiting: false) { EmptyView() }.transition(.opacity)
                    }
                }
                .modifier(ArtHover(isHovered: isHovered, cornerRadius: Screenshots.cornerRadius))
                .contentShape(Rectangle())
                .animation(GamePageHeroSize.swap, value: isChosen)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(isChosen ? "Show the game’s own picture" : "Show this screenshot large")
        .accessibilityLabel("Screenshot of \(name)")
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

struct BackButton: View {
    @Environment(Navigator.self) private var navigator

    var body: some View {
        Button {
            navigator.show(navigator.section)
        } label: {
            Label(navigator.section.title, systemImage: GlassIcon.back.symbol)
        }
        .buttonStyle(GlassButtonStyle(height: 34))
        .keyboardShortcut(.cancelAction)
    }
}
