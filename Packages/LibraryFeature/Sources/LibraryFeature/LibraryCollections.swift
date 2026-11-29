import CoreModels
import LaunchKit
import SwiftUI

struct LibraryGrid: View {
    @Environment(AppModel.self) private var model
    let items: [LibraryItem]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 20)], spacing: 18) {
            ForEach(items) { item in
                Group {
                    switch item {
                    case .game(let entry): GameCard(entry: entry)
                    case .notInstalled(let game): StoreGameCard.notInstalled(game, model: model)
                    case .epic(let game): StoreGameCard.epic(game, model: model)
                    }
                }
                .transition(Glass.appear)
            }
        }
        .animation(Glass.motion, value: items.map(\.id))
    }
}

private struct GameCard: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @State private var isHovered = false
    let entry: LibraryEntry

    var body: some View {
        let activity = model.activity(of: entry.id)
        Button {
            navigator.open(entry.id)
        } label: {
            CoverArt(entry: entry, showsName: false, iconSize: 72)
                .aspectRatio(2 / 3, contentMode: .fit)
                .overlay {
                    LinearGradient(
                        stops: [
                            .init(color: Glass.window.opacity(0.94), location: 0),
                            .init(color: Glass.window.opacity(0.55), location: 0.3),
                            .init(color: .clear, location: 0.6),
                        ], startPoint: .bottom, endPoint: .top)
                }
                .overlay(alignment: .topLeading) {
                    if let store = LibraryQuery.store(of: entry) {
                        CardBadge(store: store).padding(10)
                    }
                }
                .overlay(alignment: .bottomLeading) { caption(activity).padding(12) }
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Glass.rule) }
                .shadow(
                    color: .black.opacity(isHovered ? 0.55 : 0.4), radius: isHovered ? 24 : 14, y: isHovered ? 18 : 10
                )
                .offset(y: isHovered ? -4 : 0)
                .animation(.easeOut(duration: 0.2), value: isHovered)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .overlay(alignment: .bottomTrailing) { QuickAction(entry: entry, activity: activity).padding(12) }
        .accessibilityLabel("\(entry.displayName), \(model.statusTitle(of: entry.id))")
    }

    private func caption(_ activity: GameActivity) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(entry.displayName).font(.system(size: 14, weight: .semibold)).lineLimit(2)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                StatusDot(kind: model.statusKind(of: entry.id), size: 6)
                Text(model.statusTitle(of: entry.id)).lineLimit(2)
            }
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(Glass.colour(of: model.statusKind(of: entry.id)))
            SteamFacts(appID: entry.steamAppID)
        }
        .padding(.trailing, 46)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct QuickAction: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entry: LibraryEntry
    let activity: GameActivity

    var body: some View {
        switch activity.kind {
        case .busy:
            ProgressView().controlSize(.small).frame(width: 38, height: 38)
                .background(Glass.window.opacity(0.6), in: Circle())
                .accessibilityLabel("\(entry.displayName) is busy")
        case .running where model.isNotResponding(entry.id):
            circle("xmark", fill: Glass.colour(of: .bad), help: "Force quit \(entry.displayName)") {
                model.stop(entry.id)
            }
        case .running:
            circle("stop.fill", fill: Glass.colour(of: .running), help: "Stop \(entry.displayName)") {
                model.stop(entry.id)
            }
        case .bad where model.canTryAnotherSetup(entry.id):
            circle(
                GlassIcon.retry.symbol, fill: Glass.colour(of: .bad), help: "Try another setup for \(entry.displayName)"
            ) {
                model.tryAnotherSetup(for: entry.id)
            }
        case .ready, .ended, .bad:
            circle("play.fill", fill: Glass.primaryFill, help: "Play \(entry.displayName)") {
                GameActions(model: model, navigator: navigator).playOrStop(entry.id)
            }
        }
    }

    private func circle(_ symbol: String, fill: Color, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 13, weight: .bold))
                .foregroundStyle(Glass.primaryText)
                .frame(width: 38, height: 38)
                .background(fill, in: Circle())
                .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }
}

struct LibraryList: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let items: [LibraryItem]

    var body: some View {
        VStack(spacing: 0) {
            columns(
                sortHeader("Name", sort: .name), sortHeader("Status", sort: .status), GlassColumnHeader(title: "Store"),
                GlassColumnHeader(title: "Graphics"), GlassColumnHeader(title: "Wine"), padding: 0
            )
            .padding(.vertical, 4)
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                Group {
                    switch item {
                    case .game(let entry):
                        Button {
                            navigator.open(entry.id)
                        } label: {
                            row(entry)
                        }
                    case .notInstalled(let game):
                        Button {
                            model.installSteamGame(game.appID)
                        } label: {
                            row(game)
                        }
                        .help("Install \(game.name) in Steam")
                    case .epic(let game):
                        Button {
                            if model.activity(of: game.gameID) == .running {
                                model.stop(game.gameID)
                            } else if game.isInstalled {
                                model.playEpicGame(game)
                            } else {
                                model.installEpicGame(game)
                            }
                        } label: {
                            row(game)
                        }
                        .help(game.isInstalled ? "Play \(game.title) in Epic" : "Install \(game.title) in Epic")
                    }
                }
                .buttonStyle(.plain)
                .background(index.isMultiple(of: 2) ? Glass.stripe : .clear)
            }
        }
        .padding(8)
        .glassSurface(cornerRadius: 18)
    }

    private func row(_ entry: LibraryEntry) -> some View {
        let activity = model.activity(of: entry.id)
        return columns(
            HStack(spacing: 10) {
                CoverArt(entry: entry, showsName: false).frame(width: 22, height: 30).glassOutline(cornerRadius: 5)
                Text(entry.displayName).font(Glass.bold).lineLimit(1)
            },
            HStack(spacing: 6) {
                StatusDot(kind: model.statusKind(of: entry.id))
                Text(model.statusTitle(of: entry.id)).lineLimit(1)
            }
            .foregroundStyle(Glass.colour(of: model.statusKind(of: entry.id))),
            Text(LibraryQuery.store(of: entry)?.title ?? "Added by hand"),
            Text(model.graphicsName(for: entry)).lineLimit(1),
            Text(model.runtimeName(for: entry)).lineLimit(1)
        )
        .frame(height: 42)
        .contentShape(Rectangle())
    }

    private func row(_ game: OwnedSteamGame) -> some View {
        storeRow(
            game.name, cover: StoreCover(name: game.name, steamAppID: game.appID, showsName: false), store: .steam,
            status: Label("Not installed · Install", systemImage: GlassIcon.download.symbol))
    }

    private func row(_ game: EpicGame) -> some View {
        storeRow(
            game.title, cover: StoreCover(name: game.title, remote: game.cover, showsName: false), store: .epic,
            status: model.activity(of: game.gameID).isActive
                ? Label("\(model.statusTitle(of: game.gameID)) · Stop", systemImage: "stop.fill")
                : game.isInstalled
                    ? Label("Installed · Play", systemImage: "play.fill")
                    : Label("Not installed · Install", systemImage: GlassIcon.download.symbol))
    }

    private func storeRow(
        _ name: String, cover: StoreCover, store: LibraryStore, status: Label<Text, Image>
    ) -> some View {
        columns(
            HStack(spacing: 10) {
                cover.frame(width: 22, height: 30).glassOutline(cornerRadius: 5)
                Text(name).font(Glass.bold).lineLimit(1)
            },
            status.foregroundStyle(Glass.muted), Text(store.title), Text("Set in the store"),
            Text("\(store.title) environment")
        )
        .frame(height: 42)
        .contentShape(Rectangle())
    }

    private func sortHeader(_ title: String, sort: LibraryQuery.Sort) -> some View {
        Button {
            navigator.query.sort = sort
        } label: {
            GlassColumnHeader(title: navigator.query.sort == sort ? "\(title) ↓" : title)
        }
        .buttonStyle(.plain)
    }

    private func columns(
        _ name: some View, _ status: some View, _ store: some View, _ graphics: some View, _ wine: some View,
        padding: CGFloat = 8
    ) -> some View {
        HStack(spacing: 0) {
            name.padding(.horizontal, padding).frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            status.padding(.horizontal, padding).frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            store.padding(.horizontal, padding).frame(width: 80, alignment: .leading)
            graphics.padding(.horizontal, padding).frame(width: 170, alignment: .leading)
            wine.padding(.horizontal, padding).frame(width: 170, alignment: .leading)
        }
        .font(Glass.body)
    }
}
