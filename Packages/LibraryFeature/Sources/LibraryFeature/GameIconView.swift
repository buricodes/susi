import AppKit
import LaunchKit
import SwiftUI

@MainActor
enum LoadedImages {
    static var images: [URL: NSImage] = [:]
    static var missing: Set<URL> = []

    static func image(for key: URL, reading data: @escaping @Sendable () async -> Data?) async -> NSImage? {
        if let cached = images[key] {
            return cached
        }
        guard !missing.contains(key) else {
            return nil
        }
        guard let bytes = await Task.detached(operation: data).value, let loaded = NSImage(data: bytes) else {
            missing.insert(key)
            return nil
        }
        images[key] = loaded
        return loaded
    }
}

struct GameIconView: View {
    let program: URL
    var size: CGFloat = 32
    @State private var image: NSImage?

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image).resizable().interpolation(.high)
            } else {
                GlassIconView(GlassIcon.program.sized(size))
            }
        }
        .frame(width: size, height: size)
        .task(id: program) {
            let program = program
            image = await LoadedImages.image(for: program) { PEIcon.icoData(of: program) }
        }
    }
}

struct CoverArt: View {
    @Environment(AppModel.self) private var model
    let entry: LibraryEntry
    var kind = SteamArtwork.Kind.cover
    var showsName = true
    var iconSize: CGFloat?
    @State private var image: NSImage?

    var body: some View {
        tile
            .overlay {
                if let image {
                    Image(nsImage: image).resizable().interpolation(.high).scaledToFill().allowsHitTesting(false)
                } else if showsName {
                    VStack(spacing: 8) {
                        GameIconView(program: entry.executable)
                        Text(entry.displayName).font(Glass.heading(14)).multilineTextAlignment(.center)
                    }
                    .foregroundStyle(.white)
                    .padding(8)
                } else if let iconSize {
                    GameIconView(program: entry.executable, size: iconSize)
                }
            }
            .clipped()
            .task(id: entry.id) {
                guard let file = await model.artwork(kind, for: entry) else {
                    image = nil
                    return
                }
                image = await LoadedImages.image(for: file) { try? Data(contentsOf: file) }
            }
    }

    private var tile: some View {
        let colour = entry.id == SteamClient.gameID ? Glass.steamTile : Glass.tile(for: entry.displayName)
        return RadialGradient(
            colors: [colour, Glass.window.opacity(0.9)], center: UnitPoint(x: 0.5, y: 0.3), startRadius: 0,
            endRadius: 220
        )
        .background(Glass.window)
    }
}
