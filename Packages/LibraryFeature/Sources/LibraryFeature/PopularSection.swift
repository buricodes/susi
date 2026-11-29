import LaunchKit
import SwiftUI

struct PopularSection: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @State private var page = 0
    let games: [PopularGame]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .bottom, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Popular games to get").font(Glass.heading(22))
                    Text(subtitle).font(.system(size: 13)).foregroundStyle(Glass.muted)
                }
                Spacer()
                Button("See more") {
                    if let front = PopularGames.storeFront {
                        openURL(front)
                    }
                }
                .buttonStyle(GlassButtonStyle(height: 36))
                .font(.system(size: 13))
                HStack(spacing: 6) {
                    pageButton("chevron.left", label: "Previous", step: -1)
                    pageButton("chevron.right", label: "Next", step: 1)
                }
            }
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 18), count: PopularGames.pageSize),
                spacing: 18
            ) {
                ForEach(PopularGames.page(page, of: games)) { PopularCard(game: $0) }
            }
        }
    }

    private var subtitle: String {
        model.hasSteam
            ? "Steam opens its store in its own window, Epic in your browser. Susi never sees your account."
            : "Store pages open in your browser. Susi never sees your account."
    }

    private func pageButton(_ symbol: String, label: String, step: Int) -> some View {
        Button {
            page += step
        } label: {
            Image(systemName: symbol).font(.system(size: 13, weight: .semibold))
        }
        .buttonStyle(GlassButtonStyle(height: 36, width: 36))
        .disabled(PopularGames.pageCount(of: games) < 2)
        .accessibilityLabel(label)
    }
}

private struct PopularCard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    let game: PopularGame

    var body: some View {
        StoreCover(name: game.title, steamAppID: game.appID)
            .frame(height: 344)
            .overlay {
                LinearGradient(
                    stops: [
                        .init(color: Color(hex: 0x06080E).opacity(0.95), location: 0),
                        .init(color: Color(hex: 0x06080E).opacity(0.7), location: 0.28),
                        .init(color: .clear, location: 0.62),
                    ], startPoint: .bottom, endPoint: .top)
            }
            .overlay(alignment: .top) { topRow.padding(12) }
            .overlay(alignment: .bottomLeading) { details.padding(16) }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Glass.rule) }
            .shadow(color: .black.opacity(0.45), radius: 20, y: 18)
    }

    private var topRow: some View {
        HStack(spacing: 6) {
            CardBadge(title: game.genre)
            if game.isFree {
                Text("Free").font(.system(size: 11.5, weight: .bold)).foregroundStyle(Color(hex: 0x06281B))
                    .padding(.horizontal, 10).frame(height: 26)
                    .background(Glass.colour(of: .running), in: Capsule())
            }
            Spacer()
            Button {
                if let page = game.steamPage {
                    openURL(page)
                }
            } label: {
                Image(systemName: "arrow.up.left.and.arrow.down.right").font(.system(size: 12, weight: .semibold))
                    .frame(width: 32, height: 32)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay { Circle().strokeBorder(Glass.rule) }
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .help("More about \(game.title)")
            .accessibilityLabel("More about \(game.title)")
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 5) {
                Text(game.title).font(.system(size: 19, weight: .bold)).lineLimit(2)
                Text(game.summary).font(.system(size: 12.5)).foregroundStyle(Glass.ink.opacity(0.78)).lineLimit(3)
            }
            Label("Not tried with Susi yet", systemImage: "exclamationmark.circle")
                .font(.system(size: 11.5)).foregroundStyle(Glass.muted)
            HStack(spacing: 8) {
                storeButton(.steam, isPrimary: true) {
                    if model.hasSteam {
                        model.openSteamStore(game.appID)
                    } else if let page = game.steamPage {
                        openURL(page)
                    }
                }
                if let epic = game.epicSearch {
                    storeButton(.epic, isPrimary: false) { openURL(epic) }
                }
            }
        }
    }

    private func storeButton(_ store: LibraryStore, isPrimary: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                StoreMark(store: store, size: 16)
                Text(store.title)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(GlassButtonStyle(isPrimary: isPrimary, height: 38))
        .font(.system(size: 13, weight: .semibold))
        .accessibilityLabel("Get \(game.title) on \(store.title)")
    }
}
