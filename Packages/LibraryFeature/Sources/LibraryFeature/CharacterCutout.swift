import CoreImage
import Vision

struct CharacterCutout: Sendable {
    let image: CGImage
    let outline: CharacterOutline

    static func find(in picture: CGImage) -> CharacterCutout? {
        let handler = VNImageRequestHandler(cgImage: picture)
        let request = VNGenerateForegroundInstanceMaskRequest()
        guard (try? handler.perform([request])) != nil, let found = request.results?.first,
            let mask = try? found.generateScaledMaskForImage(forInstances: found.allInstances, from: handler),
            let outline = outline(ofMask: mask),
            let buffer = try? found.generateMaskedImage(
                ofInstances: found.allInstances, from: handler, croppedToInstancesExtent: false)
        else {
            return nil
        }
        let masked = CIImage(cvPixelBuffer: buffer)
        return CIContext().createCGImage(masked, from: masked.extent)
            .map { CharacterCutout(image: $0, outline: outline) }
    }

    private static func outline(ofMask mask: CVPixelBuffer) -> CharacterOutline? {
        CVPixelBufferLockBaseAddress(mask, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(mask, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(mask) else {
            return nil
        }
        let width = CVPixelBufferGetWidth(mask)
        let rowLength = CVPixelBufferGetBytesPerRow(mask)
        let rows = (0..<CVPixelBufferGetHeight(mask)).map { row -> ClosedRange<Int>? in
            let values = UnsafeBufferPointer(
                start: base.advanced(by: row * rowLength).assumingMemoryBound(to: Float32.self), count: width)
            guard let first = values.firstIndex(where: { $0 > 0.5 }), let last = values.lastIndex(where: { $0 > 0.5 })
            else {
                return nil
            }
            return first...last
        }
        return CharacterOutline(rows: rows, width: width)
    }
}

struct CharacterOutline: Equatable, Sendable {
    static let widest: CGFloat = 0.6
    static let shortest: CGFloat = 0.4
    static let risingTops: ClosedRange<CGFloat> = 0.004...0.25
    static let headShare: CGFloat = 0.14

    let bounds: CGRect
    let head: ClosedRange<CGFloat>

    init(bounds: CGRect, head: ClosedRange<CGFloat>) {
        self.bounds = bounds
        self.head = head
    }

    init?(rows: [ClosedRange<Int>?], width: Int) {
        guard let top = rows.firstIndex(where: { $0 != nil }), let bottom = rows.lastIndex(where: { $0 != nil }),
            let body = Self.union(rows[top...bottom]),
            let head = Self.union(rows[top...min(bottom, top + Int(CGFloat(rows.count) * Self.headShare))])
        else {
            return nil
        }
        let across = CGFloat(width)
        let down = CGFloat(rows.count)
        bounds = CGRect(
            x: CGFloat(body.lowerBound) / across, y: CGFloat(top) / down, width: CGFloat(body.count) / across,
            height: CGFloat(bottom - top + 1) / down)
        self.head = CGFloat(head.lowerBound) / across...CGFloat(head.upperBound + 1) / across
    }

    var isSingleCharacter: Bool {
        bounds.width <= Self.widest && bounds.height >= Self.shortest
    }

    var canRise: Bool {
        isSingleCharacter && Self.risingTops.contains(bounds.minY)
    }

    private static func union(_ rows: ArraySlice<ClosedRange<Int>?>) -> ClosedRange<Int>? {
        let filled = rows.compactMap { $0 }
        guard let left = filled.map(\.lowerBound).min(), let right = filled.map(\.upperBound).max() else {
            return nil
        }
        return left...right
    }
}
