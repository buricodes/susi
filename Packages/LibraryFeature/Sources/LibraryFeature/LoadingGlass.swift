import AppKit
import SwiftUI

enum SweepingLight {
    static let period: TimeInterval = 2.4
    static let bandWidth: CGFloat = 700
    static let travel: CGFloat = 3600
    static let slope = Angle.degrees(10)
    static let brightness = 0.13

    static func phase(at date: Date) -> Double {
        date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period) / period
    }

    static func band(phase: Double, over frame: CGRect) -> (start: UnitPoint, end: UnitPoint) {
        let centre = CGPoint(x: travel * phase - bandWidth - frame.minX, y: -frame.minY)
        let reach = CGSize(width: cos(slope.radians) * bandWidth / 2, height: sin(slope.radians) * bandWidth / 2)
        let width = max(frame.width, 1)
        let height = max(frame.height, 1)
        return (
            UnitPoint(x: (centre.x - reach.width) / width, y: (centre.y - reach.height) / height),
            UnitPoint(x: (centre.x + reach.width) / width, y: (centre.y + reach.height) / height)
        )
    }
}

struct LoadingGlass: View {
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @Environment(Navigator.self) private var navigator
    var isMoving = true

    var body: some View {
        Glass.placeholder
            .overlay {
                if isMoving, !reducesMotion {
                    light
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var light: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: navigator.isScrolling)) { timeline in
            GeometryReader { geometry in
                let band = SweepingLight.band(
                    phase: SweepingLight.phase(at: timeline.date), over: geometry.frame(in: .global))
                LinearGradient(
                    colors: [.clear, .white.opacity(SweepingLight.brightness), .clear], startPoint: band.start,
                    endPoint: band.end)
            }
        }
    }
}

struct LacksPicture: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

struct ArrivingPicture<StandIn: View>: View {
    static var unnoticedWait: Duration { .milliseconds(80) }

    let id: String
    let load: () async -> NSImage?
    @ViewBuilder let standIn: (_ isMissing: Bool) -> StandIn
    @State private var image: NSImage?
    @State private var isMissing = false

    var body: some View {
        Color.clear
            .overlay {
                if let image {
                    Image(nsImage: image).resizable().interpolation(.high).scaledToFill().allowsHitTesting(false)
                } else {
                    LoadingGlass(isMoving: !isMissing).overlay { standIn(isMissing) }
                }
            }
            .clipped()
            .preference(key: LacksPicture.self, value: image == nil)
            .task(id: id) { await show() }
    }

    private func show() async {
        let start = ContinuousClock.now
        let loaded = await load()
        guard !Task.isCancelled else {
            return
        }
        let isNoticed = ContinuousClock.now - start > Self.unnoticedWait
        withAnimation(isNoticed ? .easeOut(duration: 0.3) : nil) {
            image = loaded
            isMissing = loaded == nil
        }
    }
}
