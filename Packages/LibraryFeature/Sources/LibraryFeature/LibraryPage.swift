import CoreModels
import LaunchKit
import SwiftUI

struct LibraryPage: View {
    static let glowHeight: CGFloat = 640

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @State private var heroArt: HeroArt?

    var body: some View {
        let items = LibraryItem.games(
            model.entries, notInstalled: model.uninstalledSteamGames, epic: model.epicGames)
        let query = LibraryQuery(filter: navigator.query.filter, sort: navigator.query.sort)
        let shown = query.apply(to: items) { model.activity(of: $0).kind }
        let hero = LibraryHighlights.hero(items) { model.activity(of: $0).kind }
        let downloading = DownloadingItem.all(model.downloads, in: items)
        let waiting = LibraryHighlights.readyToInstall(items, leavingOut: Set(downloading.map(\.item.id)))
        let popular = model.settings.hidesPopularGames ? [] : popular
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                LibraryHero(items: hero, art: $heroArt).zIndex(1)
                if let message = message(for: items) {
                    message
                } else {
                    if !downloading.isEmpty {
                        DownloadsSection(rows: downloading)
                    }
                    if !waiting.isEmpty {
                        ReadyToInstallSection(items: waiting).tourTarget(.shelf)
                    }
                    AllGamesSection(items: items, shown: shown)
                }
                if !popular.isEmpty {
                    PopularSection(games: popular)
                }
            }
            .padding(Glass.pageInsets)
            .background(alignment: .top) { glow(isShown: !hero.isEmpty) }
        }
        .scrollIndicators(.hidden)
        .onScrollPhaseChange { _, phase in navigator.isScrolling = phase.isScrolling }
        .onDisappear { navigator.isScrolling = false }
        .task(id: [model.activity(of: SteamClient.gameID), model.activity(of: EpicGamesLauncher.gameID)]) {
            await model.followStoreLibraries()
        }
    }

    private func glow(isShown: Bool) -> some View {
        HeroGlow(art: isShown ? heroArt : nil)
            .frame(height: Self.glowHeight)
            .opacity(0.6)
            .mask { LinearGradient(colors: [.black, .black, .clear], startPoint: .top, endPoint: .bottom) }
            .mask {
                LinearGradient(
                    stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.3)],
                    startPoint: .leading, endPoint: .trailing)
            }
            .drawingGroup()
    }

    private var popular: [PopularGame] {
        PopularGames.suggestions(
            excluding: Set(model.ownedSteamGames.map(\.appID) + model.entries.compactMap(\.steamAppID)))
    }

    private func message(for items: [LibraryItem]) -> LibraryMessage? {
        if model.needsRuntime {
            return LibraryMessage(
                title: "Wine needed", text: "Susi needs a Wine runtime to run games.", action: "Get Wine"
            ) {
                navigator.show(.runtimes)
            }
        }
        if items.isEmpty {
            return LibraryMessage(
                title: "No games yet",
                text: "Set up Steam or Epic Games and sign in. The games on your account appear here.",
                action: model.hasSteam ? "Set Up Epic Games" : "Set Up Steam"
            ) { navigator.dialog = .setUp(model.hasSteam ? .epic : .steam) }
        }
        return nil
    }
}

struct LibraryHeader<Accessory: View>: View {
    @Environment(Navigator.self) private var navigator
    let title: String
    @ViewBuilder let accessory: Accessory

    var body: some View {
        HStack(spacing: 12) {
            Text(title).font(Glass.heading(26))
            Spacer()
            SearchField().frame(width: LibraryHero.panelWidth)
            accessory
        }
        .frame(height: 44)
    }
}

struct SearchField: View {
    @Environment(Navigator.self) private var navigator

    private var prompt: String {
        navigator.section == .apps ? "Search apps" : "Search games"
    }

    var body: some View {
        @Bindable var navigator = navigator
        HStack(spacing: 10) {
            GlassIconView(.search)
            TextField(prompt, text: $navigator.query.text).textFieldStyle(.plain)
                .onExitCommand { navigator.query.text = "" }
                .accessibilityLabel("\(prompt) by name")
            if !navigator.query.text.isEmpty {
                Button {
                    navigator.query.text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Glass.muted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 40)
        .background(Glass.raised, in: Capsule())
    }
}

struct LibraryMessage: View {
    let title: String
    let text: String
    let action: String
    var isPrimary = true
    let perform: () -> Void

    var body: some View {
        HStack(spacing: 24) {
            GlassIconView(.information)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(Glass.heading(20))
                Text(text).foregroundStyle(Glass.muted).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button(action, action: perform).buttonStyle(GlassButtonStyle(isPrimary: isPrimary, height: 40))
        }
        .padding(.vertical, 28)
    }
}

private struct AllGamesSection: View {
    static let pageSize = 24

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @State private var limit = Self.pageSize
    @Namespace private var pill
    let items: [LibraryItem]
    let shown: [LibraryItem]

    var body: some View {
        let visible = Array(shown.prefix(limit))
        VStack(alignment: .leading, spacing: 10) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 14) {
                    title
                    Spacer(minLength: 14)
                    filterPills
                    viewButtons
                }
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 14) {
                        title
                        Spacer()
                        viewButtons
                    }
                    filterPills
                }
            }
            if shown.isEmpty {
                noMatches
            } else if navigator.layout == .icons {
                LibraryGrid(items: visible)
            } else {
                LibraryList(items: visible)
            }
            if shown.count > visible.count {
                Button("Show \(min(Self.pageSize, shown.count - visible.count)) more of \(shown.count)") {
                    withAnimation(Glass.motion) { limit += Self.pageSize }
                }
                .buttonStyle(GlassButtonStyle(height: 36))
                .frame(maxWidth: .infinity)
                .padding(.top, 6)
            }
        }
        .onChange(of: navigator.query) { limit = Self.pageSize }
    }

    private var title: some View {
        CountedTitle(title: "All games", count: shown.count)
    }

    private var viewButtons: some View {
        HStack(spacing: 8) {
            sortButton
            LayoutButtons()
        }
    }

    private var noMatches: some View {
        LibraryMessage(
            title: "No matches", text: "No games match this filter.", action: "Clear Filters", isPrimary: false
        ) { navigator.query = LibraryQuery(sort: navigator.query.sort) }
    }

    private var filterPills: some View {
        HStack(spacing: 0) {
            ForEach(availableFilters, id: \.self) { filter in
                let isOn = navigator.query.filter == filter
                Button {
                    withAnimation(Glass.motion) { navigator.query.filter = filter }
                } label: {
                    HStack(spacing: 8) {
                        if let store = filter.store {
                            StoreMark(store: store, size: 16)
                        }
                        Text(filter.title)
                    }
                    .font(Glass.bold)
                    .foregroundStyle(isOn ? Glass.ink : Glass.muted)
                    .padding(.horizontal, 14)
                    .frame(height: 34)
                    .background {
                        if isOn {
                            Capsule().fill(Glass.selected).matchedGeometryEffect(id: "filter", in: pill)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .fixedSize()
    }

    private var availableFilters: [LibraryQuery.Filter] {
        LibraryQuery.Filter.allCases.filter { filter in
            filter != .needsAttention || navigator.query.filter == filter
                || items.contains { LibraryQuery.matches(filter, $0) { model.activity(of: $0).kind } }
        }
    }

    private var sortButton: some View {
        let byStatus = navigator.query.sort == .status
        return Button(byStatus ? "Problems first" : "A to Z") {
            navigator.query.sort = byStatus ? .name : .status
        }
        .buttonStyle(QuietButtonStyle())
        .help("Change the order")
        .fixedSize()
    }
}

struct LayoutButtons: View {
    @Environment(Navigator.self) private var navigator

    var body: some View {
        HStack(spacing: 2) {
            GlassIconButton(icon: .grid, help: "Pictures", isSelected: navigator.layout == .icons) {
                navigator.layout = .icons
            }
            GlassIconButton(icon: .list, help: "List", isSelected: navigator.layout == .list) {
                navigator.layout = .list
            }
        }
    }
}
