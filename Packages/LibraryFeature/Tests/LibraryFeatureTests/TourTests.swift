import CoreModels
import Foundation
import LaunchKit
import Testing

@testable import LibraryFeature

@MainActor
struct TourTests {
    private let window = CGSize(width: 1000, height: 640)
    private let card = CGSize(width: 340, height: 220)

    @Test func hasNineStepsWithDifferentTargets() {
        let targets = TourStep.all.compactMap(\.target)
        #expect(TourStep.all.count == 9)
        #expect(Set(targets).count == targets.count)
    }

    @Test(arguments: [
        CGRect(x: 12, y: 200, width: 240, height: 38), CGRect(x: 290, y: 500, width: 690, height: 400),
        CGRect(x: 290, y: 20, width: 690, height: 300), CGRect(x: 0, y: 0, width: 1000, height: 640),
    ])
    func keepsTheCardInsideTheWindow(target: CGRect) {
        let lit = TourPlacement.lit(target, in: window)
        let frame = CGRect(origin: TourPlacement.card(card, beside: lit, in: window), size: card)
        #expect(CGRect(origin: .zero, size: window).contains(frame))
    }

    @Test func centresTheCardWhenThereIsNothingToLight() {
        #expect(TourPlacement.lit(CGRect(x: 0, y: 900, width: 50, height: 50), in: window) == nil)
        #expect(TourPlacement.card(card, beside: nil, in: window) == CGPoint(x: 330, y: 210))
    }

    @Test func endsWithWhatTheUserNeedsNext() {
        let model = TourExamples().library
        #expect(model.tourEnding == .setUpSteam)
        model.hasCheckedRuntimes = true
        #expect(model.tourEnding == .getWine)
    }

    @Test func showsACrashWithoutTouchingTheRealLibrary() {
        let examples = TourExamples()
        #expect(examples.games.trouble(of: TourExamples.crashed.id)?.title == "Crashed after 2 minutes")
        #expect(examples.games.trouble(of: TourExamples.playable.id) == nil)
        #expect(!examples.library.uninstalledSteamGames.isEmpty)
        #expect(examples.library.environment.supportFolder.path.hasPrefix(NSTemporaryDirectory().dropLast()))
    }
}
