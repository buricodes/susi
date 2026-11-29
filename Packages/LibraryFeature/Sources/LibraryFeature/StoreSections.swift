import AppKit
import LaunchKit
import SwiftUI

enum StoreArtwork {
    static let session = URLSession(configuration: .ephemeral)

    static func download(_ address: URL) async -> Data? {
        guard address.scheme == "https", address.host() == SteamArtwork.storeHost,
            let (data, response) = try? await session.data(from: address),
            (response as? HTTPURLResponse)?.statusCode == 200
        else {
            return nil
        }
        return data
    }
}

struct SteamCover: View {
    @Environment(AppModel.self) private var model
    let appID: Int
    let name: String
    @State private var image: NSImage?

    var body: some View {
        RadialGradient(
            colors: [Glass.tile(for: name), Glass.window.opacity(0.9)], center: UnitPoint(x: 0.5, y: 0.3),
            startRadius: 0, endRadius: 220
        )
        .background(Glass.window)
        .overlay {
            if let image {
                Image(nsImage: image).resizable().interpolation(.high).scaledToFill()
            } else {
                Text(name).font(Glass.heading(16)).multilineTextAlignment(.center).padding(16)
            }
        }
        .clipped()
        .task(id: appID) {
            if let file = await model.artwork(.cover, appID: appID) {
                image = await LoadedImages.image(for: file) { try? Data(contentsOf: file) }
            } else if let address = SteamArtwork.storeAddress(.cover, appID: appID) {
                image = await LoadedImages.image(for: address) { await StoreArtwork.download(address) }
            }
        }
    }
}

struct SteamLibrarySection: View {
    @Environment(AppModel.self) private var model
    let games: [OwnedSteamGame]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                (Text("In your Steam library ") + Text("(\(games.count))").foregroundStyle(Glass.muted))
                    .font(Glass.heading(22))
                Text("Games you own on Steam that are not installed yet. Install opens Steam’s download window.")
                    .font(.system(size: 13)).foregroundStyle(Glass.muted)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 18)], spacing: 18) {
                ForEach(games) { OwnedGameCard(game: $0) }
            }
        }
    }
}

private struct OwnedGameCard: View {
    @Environment(AppModel.self) private var model
    @State private var isHovered = false
    let game: OwnedSteamGame

    var body: some View {
        Button {
            model.installSteamGame(game.appID)
        } label: {
            SteamCover(appID: game.appID, name: game.name)
                .aspectRatio(2 / 3, contentMode: .fit)
                .overlay {
                    LinearGradient(
                        stops: [
                            .init(color: Glass.window.opacity(0.94), location: 0),
                            .init(color: Glass.window.opacity(0.55), location: 0.3),
                            .init(color: .clear, location: 0.6),
                        ], startPoint: .bottom, endPoint: .top)
                }
                .overlay(alignment: .topLeading) { CardBadge(title: "Steam").padding(10) }
                .overlay(alignment: .bottomLeading) { caption.padding(12) }
                .overlay(alignment: .bottomTrailing) { installIcon.padding(12) }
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
        .help("Install \(game.name) in Steam")
        .accessibilityLabel("\(game.name), not installed. Install in Steam")
    }

    private var caption: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(game.name).font(.system(size: 14, weight: .semibold)).lineLimit(2)
            Text("Not installed").font(.system(size: 11.5, weight: .medium)).foregroundStyle(Glass.muted)
        }
        .padding(.trailing, 46)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var installIcon: some View {
        Image(systemName: GlassIcon.download.symbol).font(.system(size: 13, weight: .bold))
            .foregroundStyle(Glass.primaryText)
            .frame(width: 38, height: 38)
            .background(Glass.primaryFill, in: Circle())
            .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
    }
}

struct CardBadge: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.system(size: 11, weight: .semibold))
            .padding(.horizontal, 9)
            .frame(height: 24)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay { Capsule().strokeBorder(Glass.rule) }
    }
}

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
        SteamCover(appID: game.appID, name: game.title)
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
                storeButton("Steam", isPrimary: true) {
                    if model.hasSteam {
                        model.openSteamStore(game.appID)
                    } else if let page = game.steamPage {
                        openURL(page)
                    }
                }
                if let epic = game.epicSearch {
                    storeButton("Epic", isPrimary: false) { openURL(epic) }
                }
            }
        }
    }

    private func storeButton(_ store: String, isPrimary: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(store, systemImage: "bag").frame(maxWidth: .infinity)
        }
        .buttonStyle(GlassButtonStyle(isPrimary: isPrimary, height: 38))
        .font(.system(size: 13, weight: .semibold))
        .accessibilityLabel("Get \(game.title) on \(store)")
    }
}
