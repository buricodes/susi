import AppKit
import CoreModels
import LaunchKit
import SwiftUI

enum StoreArtwork {
    static let session = URLSession(configuration: .ephemeral)
    static let hosts = SteamGameDetails.imageHosts.union([SteamArtwork.storeHost, EpicLibrary.artworkHost])

    static func download(_ address: URL) async -> Data? {
        guard address.scheme == "https", let host = address.host(), hosts.contains(host),
            let (data, response) = try? await session.data(from: address),
            (response as? HTTPURLResponse)?.statusCode == 200
        else {
            return nil
        }
        return data
    }
}

struct StoreCover: View {
    @Environment(AppModel.self) private var model
    let name: String
    var steamAppID: Int?
    var remote: URL?
    var kind = SteamArtwork.Kind.cover
    var showsName = true
    @State private var image: NSImage?

    var body: some View {
        RadialGradient(
            colors: [Glass.tile(for: name), Glass.window.opacity(0.9)], center: UnitPoint(x: 0.5, y: 0.3),
            startRadius: 0, endRadius: 220
        )
        .background(Glass.window)
        .overlay {
            if let image {
                Image(nsImage: image).resizable().interpolation(.high).scaledToFill().allowsHitTesting(false)
            } else if showsName {
                Text(name).font(Glass.heading(16)).multilineTextAlignment(.center).padding(16)
            }
        }
        .clipped()
        .task(id: "\(steamAppID ?? 0)\(remote?.absoluteString ?? "")") {
            image = await model.storeImage(kind, appID: steamAppID, remote: remote)
        }
    }
}

extension AppModel {
    func storeImage(_ kind: SteamArtwork.Kind, appID: Int?, remote: URL?) async -> NSImage? {
        if let appID, let file = await artwork(kind, appID: appID) {
            return await LoadedImages.image(for: file) { try? Data(contentsOf: file) }
        }
        guard let address = remote ?? appID.flatMap({ SteamArtwork.storeAddress(kind, appID: $0) }) else {
            return nil
        }
        return await LoadedImages.image(for: address) { await StoreArtwork.download(address) }
    }
}

struct StoreGameCard: View {
    @State private var isHovered = false
    let name: String
    let store: LibraryStore
    let cover: StoreCover
    let status: String
    var statusKind: GameActivity.Kind?
    var steamAppID: Int?
    let symbol: String
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            cover
                .aspectRatio(2 / 3, contentMode: .fit)
                .overlay {
                    LinearGradient(
                        stops: [
                            .init(color: Glass.window.opacity(0.94), location: 0),
                            .init(color: Glass.window.opacity(0.55), location: 0.3),
                            .init(color: .clear, location: 0.6),
                        ], startPoint: .bottom, endPoint: .top)
                }
                .overlay(alignment: .topLeading) { CardBadge(store: store).padding(10) }
                .overlay(alignment: .bottomLeading) { caption.padding(12) }
                .overlay(alignment: .bottomTrailing) { actionIcon.padding(12) }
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
        .help(help)
        .accessibilityLabel("\(name), \(status). \(help)")
    }

    private var caption: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(name).font(.system(size: 14, weight: .semibold)).lineLimit(2)
            HStack(spacing: 6) {
                if let statusKind {
                    StatusDot(kind: statusKind, size: 6)
                }
                Text(status).lineLimit(1)
            }
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(statusKind.map(Glass.colour) ?? Glass.muted)
            SteamFacts(appID: steamAppID)
        }
        .padding(.trailing, 46)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var actionIcon: some View {
        Image(systemName: symbol).font(.system(size: 13, weight: .bold))
            .foregroundStyle(Glass.primaryText)
            .frame(width: 38, height: 38)
            .background(statusKind.map(Glass.colour) ?? Glass.primaryFill, in: Circle())
            .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
    }
}

extension StoreGameCard {
    @MainActor
    static func notInstalled(_ game: OwnedSteamGame, model: AppModel) -> StoreGameCard {
        StoreGameCard(
            name: game.name, store: .steam, cover: StoreCover(name: game.name, steamAppID: game.appID),
            status: "Not installed", steamAppID: game.appID, symbol: GlassIcon.download.symbol,
            help: "Install \(game.name) in Steam"
        ) { model.installSteamGame(game.appID) }
    }

    @MainActor
    static func epic(_ game: EpicGame, model: AppModel) -> StoreGameCard {
        let activity = model.activity(of: game.gameID)
        if activity.isActive {
            let isNotResponding = model.isNotResponding(game.gameID)
            return StoreGameCard(
                name: game.title, store: .epic, cover: StoreCover(name: game.title, remote: game.cover),
                status: model.statusTitle(of: game.gameID), statusKind: model.statusKind(of: game.gameID),
                symbol: isNotResponding ? "xmark" : "stop.fill",
                help: isNotResponding ? "Force quit \(game.title)" : "Stop \(game.title)"
            ) { model.stop(game.gameID) }
        }
        return StoreGameCard(
            name: game.title, store: .epic, cover: StoreCover(name: game.title, remote: game.cover),
            status: game.isInstalled ? "Installed" : "Not installed",
            symbol: game.isInstalled ? "play.fill" : GlassIcon.download.symbol,
            help: game.isInstalled
                ? "Play \(game.title) in the Epic Games Launcher" : "Install \(game.title) in the Epic Games Launcher"
        ) {
            if game.isInstalled {
                model.playEpicGame(game)
            } else {
                model.installEpicGame(game)
            }
        }
    }

}

struct CardBadge: View {
    let title: String
    var store: LibraryStore?

    init(title: String) {
        self.title = title
    }

    init(store: LibraryStore) {
        title = store.title
        self.store = store
    }

    var body: some View {
        HStack(spacing: 5) {
            if let store {
                StoreMark(store: store, size: 14)
            }
            Text(title)
        }
        .font(.system(size: 11, weight: .semibold))
        .padding(.horizontal, 8)
        .frame(height: 24)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay { Capsule().strokeBorder(Glass.rule) }
    }
}

struct StoreMark: View {
    @Environment(AppModel.self) private var model
    let store: LibraryStore
    var size: CGFloat = 22

    var body: some View {
        if let launcher = model.entries.first(where: { $0.id == store.launcher }) {
            GameIconView(program: launcher.executable, size: size)
        } else {
            Image(systemName: "bag.fill").font(.system(size: size * 0.55)).foregroundStyle(Glass.muted)
                .frame(width: size, height: size)
        }
    }
}
