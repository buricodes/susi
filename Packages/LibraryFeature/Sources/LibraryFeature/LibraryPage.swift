import CoreModels
import LaunchKit
import SwiftUI

struct LibraryPage: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @State private var picked: GameID?

    var body: some View {
        let shown = navigator.query.apply(to: model.entries) { model.activity(of: $0).kind }
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                LibraryHeader()
                if let message = message(showing: shown) {
                    message
                } else {
                    if !navigator.query.isNarrowed, let featured {
                        LibraryHero(entry: featured, recent: recent, picked: $picked)
                    }
                    YourGamesSection(entries: shown)
                }
                if !uninstalled.isEmpty {
                    SteamLibrarySection(games: uninstalled)
                }
                if !model.settings.hidesPopularGames, !navigator.query.isNarrowed, !popular.isEmpty {
                    PopularSection(games: popular)
                }
            }
            .padding(EdgeInsets(top: 22, leading: 14, bottom: 30, trailing: 30))
        }
        .scrollIndicators(.hidden)
        .task(id: model.activity(of: SteamClient.gameID)) { await model.followSteamLibrary() }
    }

    private var uninstalled: [OwnedSteamGame] {
        let text = navigator.query.text.trimmingCharacters(in: .whitespacesAndNewlines)
        return model.uninstalledSteamGames.filter { text.isEmpty || $0.name.localizedStandardContains(text) }
    }

    private var popular: [PopularGame] {
        PopularGames.suggestions(
            excluding: Set(model.ownedSteamGames.map(\.appID) + model.entries.compactMap(\.steamAppID)))
    }

    private var recent: [LibraryEntry] {
        LibraryHighlights.recent(model.entries) { model.activity(of: $0).kind }
    }

    private var featured: LibraryEntry? {
        model.entries.first { $0.id == picked }
            ?? LibraryHighlights.featured(model.entries) { model.activity(of: $0).kind }
    }

    private func message(showing shown: [LibraryEntry]) -> LibraryMessage? {
        if model.needsRuntime {
            return LibraryMessage(
                title: "Wine needed", text: "Susi needs a Wine runtime to run games.", action: "Get Wine"
            ) {
                navigator.show(.runtimes)
            }
        }
        if model.entries.isEmpty {
            return LibraryMessage(
                title: "No games yet", text: "Add a Windows game you already have installed.", action: "Add Game…"
            ) { navigator.dialog = .addGame }
        }
        guard shown.isEmpty else {
            return nil
        }
        let text = navigator.query.text.trimmingCharacters(in: .whitespacesAndNewlines)
        return LibraryMessage(
            title: "No matches",
            text: text.isEmpty ? "No games match this filter." : "No games match “\(text)” with this filter.",
            action: "Clear Filters", isPrimary: false
        ) { navigator.query = LibraryQuery(sort: navigator.query.sort) }
    }
}

private struct LibraryHeader: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator

    var body: some View {
        @Bindable var navigator = navigator
        HStack(spacing: 12) {
            Text("Library").font(Glass.heading(26))
            Spacer()
            HStack(spacing: 10) {
                GlassIconView(.search)
                TextField("Search games", text: $navigator.query.text).textFieldStyle(.plain)
                    .accessibilityLabel("Search games by name")
            }
            .padding(.horizontal, 16)
            .frame(width: 280, height: 40)
            .background(Glass.panel, in: Capsule())
            .overlay { Capsule().strokeBorder(Glass.rule) }
            if model.hasSteam {
                Button {
                    Task { await model.findSteamGames() }
                } label: {
                    Label("Find Steam Games", systemImage: "arrow.triangle.2.circlepath")
                }
                .buttonStyle(GlassButtonStyle(height: 40))
            }
            Button {
                navigator.dialog = .addGame
            } label: {
                Label("Add Game", systemImage: "plus")
            }
            .buttonStyle(GlassButtonStyle(isPrimary: true, height: 40))
            .keyboardShortcut("n")
        }
        .frame(height: 44)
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
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entries: [LibraryEntry]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                (Text("Your games ") + Text("(\(model.entries.count))").foregroundStyle(Glass.muted))
                    .font(Glass.heading(22))
                filterPills
                Text("Showing \(entries.count) of \(model.entries.count) games").font(.system(size: 13))
                    .foregroundStyle(Glass.muted)
                Spacer()
                sortButton
                GlassIconButton(icon: .grid, help: "Icons", isSelected: navigator.layout == .icons) {
                    navigator.layout = .icons
                }
                GlassIconButton(icon: .list, help: "Details", isSelected: navigator.layout == .list) {
                    navigator.layout = .list
                }
            }
            if navigator.layout == .icons {
                LibraryGrid(entries: entries)
            } else {
                LibraryList(entries: entries)
            }
        }
    }

    private var filterPills: some View {
        HStack(spacing: 4) {
            ForEach(LibraryQuery.Filter.allCases, id: \.self) { filter in
                let isOn = navigator.query.filter == filter
                Button {
                    navigator.query.filter = filter
                } label: {
                    HStack(spacing: 6) {
                        Text(filter.title)
                        Text("\(count(filter))").fontWeight(.medium).opacity(0.7)
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isOn ? Glass.primaryText : Glass.ink)
                    .padding(.horizontal, 14)
                    .frame(height: 32)
                    .background(isOn ? Glass.primaryFill : .clear, in: Capsule())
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
        model.entries.filter { LibraryQuery.matches(filter, $0, kind: model.activity(of: $0.id).kind) }.count
    }
}
