import CoreModels
import Foundation
import Testing

@testable import LibraryFeature

struct ShowcaseTests {
    private static func item(_ name: String) -> LibraryFeature.LibraryItem {
        .game(
            LibraryEntry(
                id: GameID(name.lowercased()), displayName: name, gameFolder: URL(filePath: "/Games/\(name)"),
                executableName: "\(name).exe", arguments: []))
    }

    private static let items = ["Alpha", "Bravo", "Charlie"].map(item)

    @Test func selectsTheChosenGame() {
        #expect(Showcase.selected("bravo", in: Self.items)?.name == "Bravo")
    }

    @Test func fallsBackToTheFirstGameWhenTheChosenOneIsGone() {
        #expect(Showcase.selected("removed", in: Self.items)?.name == "Alpha")
        #expect(Showcase.selected(nil, in: Self.items)?.name == "Alpha")
    }

    @Test func selectsNothingWithoutGames() {
        #expect(Showcase.selected("alpha", in: []) == nil)
        #expect(Showcase.neighbour(of: "alpha", in: [], step: 1) == nil)
    }

    @Test func slideshowWrapsAroundBothEnds() {
        #expect(Showcase.wrapping(from: "charlie", in: Self.items, step: 1)?.name == "Alpha")
        #expect(Showcase.wrapping(from: "alpha", in: Self.items, step: -1)?.name == "Charlie")
        #expect(Showcase.wrapping(from: nil, in: Self.items, step: 1)?.name == "Bravo")
        #expect(Showcase.wrapping(from: nil, in: [], step: 1) == nil)
    }

    @Test func scrollingStopsAtTheEnds() {
        #expect(Showcase.neighbour(of: "charlie", in: Self.items, step: 1)?.name == "Charlie")
        #expect(Showcase.neighbour(of: "alpha", in: Self.items, step: -2)?.name == "Alpha")
        #expect(Showcase.neighbour(of: "alpha", in: Self.items, step: 1)?.name == "Bravo")
    }

    @Test func trackpadScrollingStepsOncePerDistanceTravelled() {
        var stepper = ScrollStepper()
        let half = ScrollStepper.preciseDistance / 2
        #expect(stepper.steps(for: -half, isPrecise: true) == 0)
        #expect(stepper.steps(for: -half, isPrecise: true) == 1)
        #expect(stepper.steps(for: ScrollStepper.preciseDistance * 2, isPrecise: true) == -2)
    }

    @Test func resetForgetsPartialTrackpadTravel() {
        var stepper = ScrollStepper()
        _ = stepper.steps(for: -ScrollStepper.preciseDistance * 0.9, isPrecise: true)
        stepper.reset()
        #expect(stepper.steps(for: -ScrollStepper.preciseDistance * 0.2, isPrecise: true) == 0)
    }

    @Test func mouseWheelStepsOncePerNotch() {
        var stepper = ScrollStepper()
        #expect(stepper.steps(for: -3, isPrecise: false) == 1)
        #expect(stepper.steps(for: 1, isPrecise: false) == -1)
        #expect(stepper.steps(for: 0, isPrecise: false) == 0)
    }
}
