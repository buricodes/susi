import AppKit
import ImageIO
import LaunchKit
import SwiftUI

@MainActor
enum LoadedImages {
    static var images: [URL: NSImage] = [:]
    static let retryDelay: TimeInterval = 60
    static var missing: [URL: Date] = [:]

    static func image(for key: URL, reading data: @escaping @Sendable () async -> Data?) async -> NSImage? {
        if let cached = images[key] {
            return cached
        }
        if let failed = missing[key], Date.now.timeIntervalSince(failed) < retryDelay {
            return nil
        }
        guard let loaded = await Task.detached(operation: { await data().flatMap(decoded) }).value else {
            missing[key] = .now
            return nil
        }
        let image = NSImage(cgImage: loaded, size: CGSize(width: loaded.width, height: loaded.height))
        images[key] = image
        return image
    }

    static func programIcon(of program: URL) async -> NSImage? {
        await image(for: program) { PEIcon.icoData(of: program) }
    }

    private nonisolated static func decoded(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            return nil
        }
        let largest = (0..<CGImageSourceGetCount(source)).max { width(of: $0, in: source) < width(of: $1, in: source) }
        let options = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
        return largest.flatMap { CGImageSourceCreateImageAtIndex(source, $0, options) }
    }

    private nonisolated static func width(of index: Int, in source: CGImageSource) -> Int {
        let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
        return properties?[kCGImagePropertyPixelWidth] as? Int ?? 0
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
            image = await LoadedImages.programIcon(of: program)
        }
    }
}

struct CoverArt: View {
    @Environment(AppModel.self) private var model
    let entry: LibraryEntry
    var kind = SteamArtwork.Kind.cover
    var iconSize: CGFloat = 16

    var body: some View {
        ArrivingPicture(id: entry.id.rawValue) {
            guard let file = await model.artwork(kind, for: entry) else {
                return nil
            }
            return await LoadedImages.image(for: file) { try? Data(contentsOf: file) }
        } standIn: { isMissing in
            if isMissing {
                GameIconView(program: entry.executable, size: iconSize)
            }
        }
    }
}
