import CoreModels
import LaunchKit
import SwiftUI

enum GamePageHeroSize {
    static let height: CGFloat = 500
    static let textWidth: CGFloat = 340
    static let textShadeFade: CGFloat = 130
    static let screenshotSize = CGSize(width: 168, height: 96)
    static let screenshotCount = 3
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

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            background
            HStack(alignment: .bottom, spacing: 24) {
                details.frame(maxWidth: Size.textWidth, alignment: .leading)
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
    }

    private var background: some View {
        RisingPicture(art: art, isWaiting: !hasLoaded) {
            LinearGradient(
                stops: [
                    .init(color: Glass.window.opacity(0.88), location: 0),
                    .init(color: Glass.window.opacity(0.55), location: 0.4),
                    .init(color: Glass.window.opacity(0), location: 0.72),
                ], startPoint: .leading, endPoint: .trailing)
        }
        .overlay(alignment: .leading) {
            LinearGradient(
                stops: [
                    .init(color: Glass.window.opacity(0.75), location: 0),
                    .init(color: Glass.window.opacity(0.65), location: 0.6),
                    .init(color: Glass.window.opacity(0), location: 1),
                ], startPoint: .leading, endPoint: .trailing
            )
            .frame(width: Size.textWidth + Size.textShadeFade)
        }
        .mask {
            LinearGradient(
                stops: [
                    .init(color: .black, location: 0), .init(color: .black, location: 0.55),
                    .init(color: .clear, location: 1),
                ], startPoint: .top, endPoint: .bottom)
        }
    }

    private var details: some View {
        let actions = GameActions(model: model, navigator: navigator)
        let status = actions.status(of: item)
        return VStack(alignment: .leading, spacing: 16) {
            GenreTags(genres: blurb.genres)
            GameLogo(image: logo, name: item.name, showsName: hasLoaded)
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
            HStack(spacing: 16) {
                MainActionButton(action: actions.mainAction(of: item)).keyboardShortcut("r")
                if let start = startBesideRetry(actions) {
                    Button(start.title, action: start.perform).buttonStyle(QuietButtonStyle())
                }
            }
        }
    }

    private func startBesideRetry(_ actions: GameActions) -> ItemAction? {
        guard let game = item.gameID, model.canTryAnotherSetup(game), !model.activity(of: game).isActive else {
            return nil
        }
        return actions.startAction(of: item)
    }

    private func screenshots(_ count: Int) -> some View {
        let shown = Array(blurb.screenshots.prefix(count))
        return Screenshots(addresses: shown, name: item.name)
            .frame(
                width: Size.screenshotSize.width * CGFloat(shown.count) + 12 * CGFloat(max(shown.count - 1, 0)),
                height: Size.screenshotSize.height
            )
            .shadow(color: .black.opacity(0.4), radius: 14, y: 8)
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
        }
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

struct StoreItemDetails: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let item: LibraryItem
    let store: LibraryStore

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            StatStrip(stats: stats)
            HStack(spacing: 16) {
                Text("\(store.title) installs and starts this game. Graphics settings are on the store’s page.")
                    .foregroundStyle(Glass.muted).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Button("\(store.title) Settings") { navigator.open(store.launcher) }
                    .buttonStyle(GlassButtonStyle(height: 34))
            }
        }
    }

    private var stats: [Stat] {
        let status = GameActions(model: model, navigator: navigator).status(of: item)
        var stats = [Stat(title: "Store", value: store.title), Stat(title: "Status", value: status.title)]
        if case .epic(let game) = item, let developer = game.developer {
            stats.append(Stat(title: "Made by", value: developer))
        }
        return stats
    }
}
