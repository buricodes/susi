import AppKit
import SwiftUI

private struct ScrollWheelSteps: ViewModifier {
    let onStep: (Int) -> Void
    @State private var monitor: Any?
    @State private var stepper = ScrollStepper()

    func body(content: Content) -> some View {
        content
            .onHover { isInside in
                if isInside {
                    start()
                } else {
                    stop()
                }
            }
            .onDisappear { stop() }
    }

    private func start() {
        guard monitor == nil else {
            return
        }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
            let vertical = event.scrollingDeltaY
            let horizontal = event.scrollingDeltaX
            let isPrecise = event.hasPreciseScrollingDeltas
            let isMomentum = !event.momentumPhase.isEmpty
            let hasBegun = event.phase.contains(.began)
            let isHandled = MainActor.assumeIsolated {
                handle(
                    vertical: vertical, horizontal: horizontal, isPrecise: isPrecise, isMomentum: isMomentum,
                    hasBegun: hasBegun)
            }
            return isHandled ? nil : event
        }
    }

    private func stop() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
        stepper.reset()
    }

    private func handle(
        vertical: CGFloat, horizontal: CGFloat, isPrecise: Bool, isMomentum: Bool, hasBegun: Bool
    ) -> Bool {
        guard abs(vertical) > abs(horizontal) else {
            return false
        }
        guard !isMomentum else {
            return true
        }
        if hasBegun {
            stepper.reset()
        }
        let steps = stepper.steps(for: vertical, isPrecise: isPrecise)
        if steps != 0 {
            onStep(steps)
        }
        return true
    }
}

extension View {
    func scrollWheelSteps(_ onStep: @escaping (Int) -> Void) -> some View {
        modifier(ScrollWheelSteps(onStep: onStep))
    }
}
