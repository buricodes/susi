import CoreModels
import LaunchKit
import SwiftUI

struct LibraryPage: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator

    var body: some View {
        let items = LibraryItem.games(
            model.entries, notInstalled: model.uninstalledSteamGames, epic: model.epicGames)
        let shown = navigator.query.apply(to: items) { model.activity(of: $0).kind }
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                if heroSlides.isEmpty {
                    LibraryHeader(title: "Library") { EmptyView() }
                } else {
                    LibraryHero(slides: heroSlides)
                }
                if let message = message(for: items) {
                    message
                } else {
                    YourGamesSection(items: items, shown: shown)
                }
                let morePopular = Array(popular.dropFirst(HeroSlide.popularLimit))
                if !model.settings.hidesPopularGames, !navigator.query.isNarrowed, !morePopular.isEmpty {
                    PopularSection(games: morePopular)
                }
            }
            .padding(EdgeInsets(top: 22, leading: 14, bottom: 30, trailing: 30))
        }
        .scrollIndicators(.hidden)
        .task(id: [model.activity(of: SteamClient.gameID), model.activity(of: EpicGamesLauncher.gameID)]) {
            await model.followStoreLibraries()
        }
    }

    private var popular: [PopularGame] {
        PopularGames.suggestions(
            excluding: Set(model.ownedSteamGames.map(\.appID) + model.entries.compactMap(\.steamAppID)))
    }

    private var games: [LibraryEntry] {
        model.entries.filter { LibraryShelf.of($0) == .games }
    }

    private var heroSlides: [HeroSlide] {
        HeroSlide.slides(
            featured: LibraryHighlights.featured(games) { model.activity(of: $0).kind },
            popular: model.settings.hidesPopularGames ? [] : popular)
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
            SearchField().frame(width: 280)
            accessory
        }
        .frame(height: 44)
    }
}

struct SearchField: View {
    @Environment(Navigator.self) private var navigator

    var body: some View {
        @Bindable var navigator = navigator
        HStack(spacing: 10) {
            GlassIconView(.search)
            TextField("Search games", text: $navigator.query.text).textFieldStyle(.plain)
                .onExitCommand { navigator.query.text = "" }
                .accessibilityLabel("Search games by name")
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
        .background(Glass.panel, in: Capsule())
        .background(.ultraThinMaterial, in: Capsule())
        .overlay { Capsule().strokeBorder(Glass.rule) }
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
                .frame(width: 64, height: 64)
                .background(Glass.raised, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(Glass.heading(20))
                Text(text).foregroundStyle(Glass.muted).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button(action, action: perform).buttonStyle(GlassButtonStyle(isPrimary: isPrimary, height: 40))
        }
        .padding(28)
        .glassSurface(cornerRadius: 24)
    }
}

private struct YourGamesSection: View {
    static let pageSize = 24

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @State private var limit = Self.pageSize
    @Namespace private var pill
    let items: [LibraryItem]
    let shown: [LibraryItem]

    var body: some View {
        let visible = Array(shown.prefix(limit))
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                (Text("Your games ") + Text("(\(items.count))").foregroundStyle(Glass.muted))
                    .font(Glass.heading(22))
                filterPills
                Spacer()
                SearchField().frame(width: 240)
                sortButton
                GlassIconButton(icon: .grid, help: "Icons", isSelected: navigator.layout == .icons) {
                    navigator.layout = .icons
                }
                GlassIconButton(icon: .list, help: "Details", isSelected: navigator.layout == .list) {
                    navigator.layout = .list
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
                HStack(spacing: 12) {
                    Spacer()
                    Text("Showing \(visible.count) of \(shown.count)").font(.system(size: 13))
                        .foregroundStyle(Glass.muted)
                    Button("Load \(min(Self.pageSize, shown.count - visible.count)) More") {
                        withAnimation(Glass.motion) { limit += Self.pageSize }
                    }
                    .buttonStyle(GlassButtonStyle(height: 38))
                    Spacer()
                }
                .padding(.top, 6)
            }
        }
        .onChange(of: navigator.query) { limit = Self.pageSize }
    }

    private var noMatches: some View {
        let text = navigator.query.text.trimmingCharacters(in: .whitespacesAndNewlines)
        return LibraryMessage(
            title: "No matches",
            text: text.isEmpty ? "No games match this filter." : "No games match “\(text)” with this filter.",
            action: "Clear Filters", isPrimary: false
        ) { navigator.query = LibraryQuery(sort: navigator.query.sort) }
    }

    private var filterPills: some View {
        HStack(spacing: 4) {
            ForEach(LibraryQuery.Filter.allCases, id: \.self) { filter in
                let isOn = navigator.query.filter == filter
                Button {
                    withAnimation(Glass.motion) { navigator.query.filter = filter }
                } label: {
                    HStack(spacing: 6) {
                        Text(filter.title)
                        Text("\(count(filter))").fontWeight(.medium).opacity(0.7)
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isOn ? Glass.primaryText : Glass.ink)
                    .padding(.horizontal, 14)
                    .frame(height: 32)
                    .background {
                        if isOn {
                            Capsule().fill(Glass.primaryFill).matchedGeometryEffect(id: "filter", in: pill)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Glass.panel, in: Capsule())
        .overlay { Capsule().strokeBorder(Glass.rule) }
    }

    private var sortButton: some View {
        let byStatus = navigator.query.sort == .status
        return Button {
            navigator.query.sort = byStatus ? .name : .status
        } label: {
            Label(byStatus ? "Problems first" : "By name", systemImage: "arrow.up.arrow.down")
        }
        .buttonStyle(GlassButtonStyle(height: 34))
        .font(.system(size: 13))
    }

    private func count(_ filter: LibraryQuery.Filter) -> Int {
        items.filter { LibraryQuery.matches(filter, $0) { model.activity(of: $0).kind } }.count
    }
}
