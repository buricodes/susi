import AppKit
import CoreModels
import LaunchKit
import SwiftUI

enum StoreArtwork {
    static let session = URLSession(configuration: .ephemeral)
    static let hosts = SteamGameDetails.imageHosts.union([
        SteamArtwork.storeHost, SteamStorePage.host, EpicLibrary.artworkHost,
    ])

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
        .task(id: "\(kind.rawValue)\(steamAppID ?? 0)\(remote?.absoluteString ?? "")") {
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

struct StatusPill: View {
    let kind: GameActivity.Kind
    let title: String

    var body: some View {
        HStack(spacing: 6) {
            StatusDot(kind: kind)
            Text(title).lineLimit(1)
        }
        .font(.system(size: 12, weight: .semibold))
        .foregroundStyle(Glass.colour(of: kind))
        .padding(.horizontal, 10)
        .frame(height: 26)
        .background(Glass.colour(of: kind).opacity(0.18), in: Capsule())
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
