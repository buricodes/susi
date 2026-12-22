import AppKit
import CoreModels
import LaunchKit
import SwiftUI

struct InstalledShowcase: View {
    static let minimumHeight: CGFloat = 540
    static let shape = RoundedRectangle(cornerRadius: Glass.cornerRadius, style: .continuous)

    @Environment(AppModel.self) private var model
    let items: [LibraryItem]
    @State private var selectedID: String?
    @State private var backdrop: NSImage?
    @State private var tint = Glass.accent

    var body: some View {
        if let current = Showcase.selected(selectedID, in: items) {
            ZStack(alignment: .topLeading) {
                ShowcaseBackdrop(image: backdrop, tint: tint)
                VStack(alignment: .leading, spacing: 0) {
                    ShowcaseStrip(items: items, selectedID: current.id, tint: tint) { selectedID = $0 }
                    Spacer(minLength: 20)
                    ShowcaseDetails(item: current)
                }
                .padding(.vertical, 36)
            }
            .frame(maxWidth: .infinity, minHeight: Self.minimumHeight, maxHeight: .infinity)
            .clipShape(Self.shape)
            .overlay { Self.shape.stroke(Glass.rule, lineWidth: 1) }
            .padding([.top, .bottom, .trailing], Glass.windowMargin)
            .animation(.easeInOut(duration: 0.6), value: tint)
            .scrollWheelSteps { step in
                if let next = Showcase.neighbour(of: selectedID, in: items, step: step, wraps: false) {
                    selectedID = next.id
                }
            }
            .task(id: current.id) { await showArt(of: current) }
        }
    }

    private func showArt(of item: LibraryItem) async {
        let image = await model.storeImage(.hero, appID: item.steamAppID, remote: item.remoteArtwork)
        withAnimation(.easeInOut(duration: 0.6)) {
            backdrop = image
            tint = image.flatMap(ArtworkTint.colour).map { Color(nsColor: $0) } ?? Glass.tile(for: item.name)
        }
    }
}

private struct ShowcaseBackdrop: View {
    let image: NSImage?
    let tint: Color

    var body: some View {
        Glass.window
            .overlay {
                if let image {
                    Image(nsImage: image).resizable().interpolation(.high).scaledToFill().allowsHitTesting(false)
                        .transition(.opacity)
                }
            }
            .overlay { tint.blendMode(.color).opacity(0.55) }
            .overlay { Rectangle().strokeBorder(tint.opacity(0.7), lineWidth: 70).blur(radius: 70) }
            .overlay {
                LinearGradient(
                    stops: [
                        .init(color: Glass.window.opacity(0.95), location: 0),
                        .init(color: Glass.window.opacity(0.65), location: 0.4),
                        .init(color: Glass.window.opacity(0), location: 0.75),
                    ], startPoint: .leading, endPoint: .trailing)
            }
            .overlay {
                LinearGradient(
                    stops: [
                        .init(color: Glass.window.opacity(0.75), location: 0),
                        .init(color: Glass.window.opacity(0), location: 0.4),
                        .init(color: Glass.window.opacity(0), location: 0.7),
                        .init(color: Glass.window.opacity(0.85), location: 1),
                    ], startPoint: .top, endPoint: .bottom)
            }
            .clipped()
    }
}

private struct ShowcaseStrip: View {
    static let tileSize: CGFloat = 92
    static let selectedSize: CGFloat = 128

    let items: [LibraryItem]
    let selectedID: String
    let tint: Color
    let select: (String) -> Void

    var body: some View {
        VStack(alignment: .trailing, spacing: 12) {
            ScrollViewReader { reader in
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(items) { item in
                            tile(item).id(item.id)
                        }
                    }
                    .padding(.horizontal, 28)
                    .padding(.vertical, 4)
                }
                .scrollIndicators(.hidden)
                .onChange(of: selectedID) { _, id in
                    withAnimation(Glass.motion) { reader.scrollTo(id, anchor: .center) }
                }
            }
            if items.count > 1 {
                HStack(spacing: 8) {
                    arrow("chevron.left", label: "Previous game", step: -1)
                    arrow("chevron.right", label: "Next game", step: 1)
                }
                .padding(.horizontal, 28)
            }
        }
    }

    private func tile(_ item: LibraryItem) -> some View {
        let isSelected = item.id == selectedID
        let size = isSelected ? Self.selectedSize : Self.tileSize
        let shape = RoundedRectangle(cornerRadius: isSelected ? 22 : 18, style: .continuous)
        return Button {
            select(item.id)
        } label: {
            ShowcaseCover(item: item)
                .frame(width: size, height: size)
                .clipShape(shape)
                .overlay { shape.strokeBorder(isSelected ? tint : Glass.rule, lineWidth: isSelected ? 3 : 1) }
                .shadow(color: isSelected ? tint.opacity(0.55) : .black.opacity(0.4), radius: isSelected ? 18 : 8, y: 6)
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .animation(Glass.motion, value: isSelected)
        .help(item.name)
        .accessibilityLabel(item.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func arrow(_ symbol: String, label: String, step: Int) -> some View {
        Button {
            if let next = Showcase.neighbour(of: selectedID, in: items, step: step) {
                select(next.id)
            }
        } label: {
            Image(systemName: symbol).font(.system(size: 12, weight: .semibold)).frame(width: 34, height: 34)
                .background(.ultraThinMaterial, in: Circle())
                .overlay { Circle().strokeBorder(Glass.rule) }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

private struct ShowcaseCover: View {
    let item: LibraryItem

    var body: some View {
        switch item {
        case .game(let entry): CoverArt(entry: entry)
        case .notInstalled(let game): StoreCover(name: game.name, steamAppID: game.appID)
        case .epic(let game): StoreCover(name: game.title, remote: game.cover)
        }
    }
}

private struct ShowcaseDetails: View {
    @Environment(AppModel.self) private var model
    let item: LibraryItem
    @State private var details: SteamGameDetails?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            badges
            Text(item.name).font(.system(size: 46, weight: .bold)).lineLimit(2).minimumScaleFactor(0.6)
            if let summary = details?.summary {
                Text(summary).foregroundStyle(Glass.ink.opacity(0.8)).lineLimit(3)
            }
            if let facts = details.flatMap(SteamFacts.text) {
                Text(facts).font(.system(size: 12, weight: .medium)).foregroundStyle(Glass.ink.opacity(0.7))
            }
            ShowcaseActions(item: item).padding(.top, 6)
        }
        .padding(.horizontal, 36)
        .frame(maxWidth: 640, alignment: .leading)
        .task(id: item.id) {
            details = nil
            if let appID = item.steamAppID {
                details = await model.steamDetails(appID: appID)
            }
        }
    }

    private var badges: some View {
        HStack(spacing: 8) {
            if let game = item.gameID {
                let kind = model.statusKind(of: game)
                if kind == .ready || kind == .ended {
                    StatusPill(kind: .ready, title: "Installed")
                } else {
                    StatusPill(kind: kind, title: model.statusTitle(of: game))
                }
            }
            if let store = store {
                CardBadge(store: store)
            }
        }
    }

    private var store: LibraryStore? {
        switch item {
        case .game(let entry): LibraryQuery.store(of: entry)
        case .notInstalled: .steam
        case .epic: .epic
        }
    }
}

private struct ShowcaseActions: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let item: LibraryItem

    var body: some View {
        HStack(spacing: 10) {
            switch item {
            case .game(let entry):
                playButton(entry.id) { GameActions(model: model, navigator: navigator).playOrStop(entry.id) }
                Button("Game Details") { navigator.open(entry.id) }
                    .buttonStyle(GlassButtonStyle(height: 46))
            case .epic(let game):
                playButton(game.gameID) {
                    if model.activity(of: game.gameID) == .running {
                        model.stop(game.gameID)
                    } else {
                        model.playEpicGame(game)
                    }
                }
            case .notInstalled(let game):
                Button {
                    model.installSteamGame(game.appID)
                } label: {
                    Label("Install", systemImage: GlassIcon.download.symbol)
                }
                .buttonStyle(GlassButtonStyle(isPrimary: true, height: 46))
            }
        }
    }

    private func playButton(_ game: GameID, action: @escaping () -> Void) -> some View {
        let isRunning = model.activity(of: game) == .running
        return Button(action: action) {
            Label(isRunning ? "Stop" : "Play", systemImage: isRunning ? "stop.fill" : "play.fill")
        }
        .buttonStyle(GlassButtonStyle(isPrimary: true, height: 46))
        .disabled(model.activity(of: game).kind == .busy)
    }
}
