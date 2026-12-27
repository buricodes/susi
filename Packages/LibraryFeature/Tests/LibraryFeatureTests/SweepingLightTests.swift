import Foundation
import Testing

@testable import LibraryFeature

struct SweepingLightTests {
    @Test func cardsSideBySideShareOneBand() {
        let left = CGRect(x: 0, y: 40, width: 200, height: 100)
        let right = CGRect(x: 300, y: 40, width: 400, height: 100)

        let inLeft = SweepingLight.band(phase: 0.4, over: left).start
        let inRight = SweepingLight.band(phase: 0.4, over: right).start

        #expect(abs((left.minX + inLeft.x * left.width) - (right.minX + inRight.x * right.width)) < 0.001)
        #expect(abs(inLeft.y - inRight.y) < 0.001)
    }

    @Test func theLightStartsAndEndsOutsideTheWindow() {
        let window = CGRect(x: 0, y: 0, width: 2000, height: 1200)

        #expect(SweepingLight.band(phase: 0, over: window).end.x < 0)
        #expect(SweepingLight.band(phase: 1, over: window).start.x > 1)
    }

    @Test func thePhaseRepeats() {
        let start = Date(timeIntervalSinceReferenceDate: 0)

        #expect(SweepingLight.phase(at: start) == 0)
        #expect(abs(SweepingLight.phase(at: start.addingTimeInterval(SweepingLight.period * 1.5)) - 0.5) < 0.001)
    }
}
