import AppKit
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

    private static func solid(red: CGFloat, green: CGFloat, blue: CGFloat) throws -> CGImage {
        let context = try #require(
            CGContext(
                data: nil, width: 8, height: 8, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(red: red, green: green, blue: blue, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        return try #require(context.makeImage())
    }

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

    @Test func neighbourWrapsAroundBothEnds() {
        #expect(Showcase.neighbour(of: "charlie", in: Self.items, step: 1)?.name == "Alpha")
        #expect(Showcase.neighbour(of: "alpha", in: Self.items, step: -1)?.name == "Charlie")
        #expect(Showcase.neighbour(of: "alpha", in: Self.items, step: 1)?.name == "Bravo")
    }

    @Test func scrollingStopsAtTheEnds() {
        #expect(Showcase.neighbour(of: "charlie", in: Self.items, step: 1, wraps: false)?.name == "Charlie")
        #expect(Showcase.neighbour(of: "alpha", in: Self.items, step: -2, wraps: false)?.name == "Alpha")
        #expect(Showcase.neighbour(of: "alpha", in: Self.items, step: 1, wraps: false)?.name == "Bravo")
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

    @Test func tintFollowsTheArtworkHue() throws {
        let tint = try #require(ArtworkTint.colour(of: Self.solid(red: 0.6, green: 0.1, blue: 0.1)))
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        var alpha: CGFloat = 0
        tint.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha)
        #expect(hue < 0.03 || hue > 0.97)
        #expect(saturation >= ArtworkTint.minimumSaturation)
        #expect(abs(brightness - ArtworkTint.brightness) < 0.01)
    }

    @Test func tintRaisesDullColoursToTheMinimumSaturation() {
        let dull = NSColor(hue: 0.6, saturation: 0.2, brightness: 0.3, alpha: 1)
        #expect(abs(ArtworkTint.vivid(dull).saturationComponent - ArtworkTint.minimumSaturation) < 0.01)
    }

    @Test func tintKeepsGreyArtworkGrey() {
        let grey = NSColor(srgbRed: 0.4, green: 0.4, blue: 0.4, alpha: 1)
        #expect(ArtworkTint.vivid(grey).saturationComponent < ArtworkTint.greyLimit)
    }
}
