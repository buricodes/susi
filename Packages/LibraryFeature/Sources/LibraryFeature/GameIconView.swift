import AppKit
import LaunchKit
import SwiftUI

@MainActor
enum GameIconCache {
    static var images: [URL: NSImage] = [:]
    static var missing: Set<URL> = []
}

struct GameIconView: View {
    static let size: CGFloat = 32

    let program: URL
    @State private var image: NSImage?

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image).resizable().interpolation(.high)
            } else {
                Image(systemName: "gamecontroller").foregroundStyle(.secondary)
            }
        }
        .frame(width: Self.size, height: Self.size)
        .task(id: program) { await load() }
    }

    private func load() async {
        if let cached = GameIconCache.images[program] {
            image = cached
            return
        }
        guard !GameIconCache.missing.contains(program) else {
            return
        }
        let program = program
        let data = await Task.detached { PEIcon.icoData(of: program) }.value
        guard let data, let loaded = NSImage(data: data) else {
            GameIconCache.missing.insert(program)
            return
        }
        GameIconCache.images[program] = loaded
        image = loaded
    }
}
