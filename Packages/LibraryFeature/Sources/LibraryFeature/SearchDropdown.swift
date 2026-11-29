import LaunchKit
import SwiftUI

struct SearchDropdown: View {
    static let resultLimit = 5

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        let results = matches
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                GlassIconView(.search)
                TextField("Search your games", text: $text).textFieldStyle(.plain).focused($isFocused)
                    .onSubmit { results.first.map(choose) }
                    .onExitCommand { text = "" }
                    .accessibilityLabel("Search your games by name")
                if !text.isEmpty {
                    Button {
                        text = ""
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
            if !trimmed.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    if results.isEmpty {
                        Text("No games match “\(trimmed)”").foregroundStyle(Glass.muted).padding(12)
                    }
                    ForEach(results) { item in
                        SearchResultRow(item: item) { choose(item) }
                    }
                }
                .padding(6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Glass.window.opacity(0.55), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .glassSurface(cornerRadius: 18)
                .shadow(color: .black.opacity(0.5), radius: 24, y: 12)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(Glass.motion, value: trimmed.isEmpty)
        .animation(Glass.motion, value: results.map(\.id))
    }

    private var trimmed: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var matches: [LibraryItem] {
        guard !trimmed.isEmpty else {
            return []
        }
        let items = LibraryItem.games(model.entries, notInstalled: model.uninstalledSteamGames, epic: model.epicGames)
        return Array(
            LibraryQuery(text: trimmed).apply(to: items) { model.activity(of: $0).kind }.prefix(Self.resultLimit))
    }

    private func choose(_ item: LibraryItem) {
        text = ""
        switch item {
        case .game(let entry): navigator.open(entry.id)
        case .notInstalled(let game): model.installSteamGame(game.appID)
        case .epic(let game) where game.isInstalled: model.playEpicGame(game)
        case .epic(let game): model.installEpicGame(game)
        }
    }
}

private struct SearchResultRow: View {
    @Environment(AppModel.self) private var model
    @State private var isHovered = false
    let item: LibraryItem
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                cover.frame(width: 30, height: 40).glassOutline(cornerRadius: 6)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name).font(Glass.bold).lineLimit(1)
                    Text(subtitle).font(Glass.small).foregroundStyle(Glass.muted).lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: symbol).font(.system(size: 11, weight: .bold)).foregroundStyle(Glass.muted)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(isHovered ? Glass.selected : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }

    @ViewBuilder
    private var cover: some View {
        switch item {
        case .game(let entry): CoverArt(entry: entry, showsName: false)
        case .notInstalled(let game): StoreCover(name: game.name, steamAppID: game.appID, showsName: false)
        case .epic(let game): StoreCover(name: game.title, remote: game.cover, showsName: false)
        }
    }

    private var subtitle: String {
        switch item {
        case .game(let entry):
            "\(LibraryQuery.store(of: entry)?.title ?? "Added by hand") · \(model.activity(of: entry.id).title)"
        case .notInstalled: "Steam · Not installed"
        case .epic(let game): "Epic Games · \(game.isInstalled ? "Installed" : "Not installed")"
        }
    }

    private var symbol: String {
        switch item {
        case .game: "chevron.right"
        case .notInstalled: GlassIcon.download.symbol
        case .epic(let game): game.isInstalled ? "play.fill" : GlassIcon.download.symbol
        }
    }
}
