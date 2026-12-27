import LaunchKit
import SwiftUI

struct PopularSection: View {
    @Environment(AppModel.self) private var model
    @State private var page = 0
    let games: [PopularGame]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 6) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Popular games to get").font(Glass.heading(19))
                    Text(subtitle).foregroundStyle(Glass.muted).fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                PageArrow(symbol: "chevron.left", label: "Previous games") { page -= 1 }
                PageArrow(symbol: "chevron.right", label: "More games") { page += 1 }
            }
            HStack(alignment: .top, spacing: 16) {
                ForEach(Paging.page(page, of: games, size: PopularGames.pageSize)) { game in
                    PopularCard(game: game).frame(maxWidth: .infinity)
                }
            }
            .id(page)
            .transition(.opacity)
            .animation(.easeOut(duration: 0.25), value: page)
        }
    }

    private var subtitle: String {
        model.hasSteam
            ? "Not tried with Susi yet. Steam opens its own window, Epic opens in your browser."
            : "Not tried with Susi yet. Store pages open in your browser."
    }
}

private struct PopularCard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @Environment(Navigator.self) private var navigator
    @State private var isPointedAt = false
    let game: PopularGame

    private var isHovered: Bool {
        isPointedAt && !navigator.isScrolling
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: openSteam) {
                WidePicture(
                    isHovered: isHovered, glowID: "popular-\(game.appID)",
                    glow: { await model.storeImage(.wide, appID: game.appID, remote: nil) },
                    picture: { StoreCover(name: game.title, steamAppID: game.appID, kind: .wide, showsName: false) })
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Get \(game.title) on Steam")
            VStack(alignment: .leading, spacing: 4) {
                Text(game.title).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                Text(game.isFree ? "\(game.genre), free" : game.genre).font(.system(size: 12))
                    .foregroundStyle(Glass.muted).lineLimit(1)
            }
            HStack(spacing: 2) {
                storeButton(.steam, action: openSteam)
                if let epic = game.epicSearch {
                    storeButton(.epic) { openURL(epic) }
                }
            }
            .padding(.leading, -8)
        }
        .help(game.summary)
        .onHover { isPointedAt = $0 }
    }

    private func openSteam() {
        if model.hasSteam {
            model.openSteamStore(game.appID)
        } else if let page = game.steamPage {
            openURL(page)
        }
    }

    private func storeButton(_ store: LibraryStore, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            StoreMark(store: store, size: 18).frame(width: 34, height: 34).contentShape(Rectangle())
        }
        .buttonStyle(QuietButtonStyle())
        .help("Get it on \(store.title)")
        .accessibilityLabel("Get \(game.title) on \(store.title)")
    }
}
