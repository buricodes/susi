import AppKit
import LaunchKit
import Testing

@testable import LibraryFeature

struct HeroArtTests {
    private static let picture = CGSize(width: 1920, height: 620)
    private static let card = CGSize(width: 756, height: 372)
    private static let character = outline(CGRect(x: 0.6, y: 0.03, width: 0.3, height: 0.97))

    private static func outline(_ bounds: CGRect, head: ClosedRange<CGFloat>? = nil) -> CharacterOutline {
        CharacterOutline(bounds: bounds, head: head ?? bounds.minX...bounds.maxX)
    }

    private static func placement(
        _ character: CharacterOutline?, picture: CGSize = picture, card: CGSize = card
    ) -> HeroPlacement {
        HeroPlacement(picture: picture, character: character, card: card, rise: 36)
    }

    @Test(arguments: [
        CGRect(x: 0.6, y: 0.03, width: 0.3, height: 0.97), CGRect(x: 0, y: 0.2, width: 0.2, height: 0.8),
        CGRect(x: 0.6, y: 0, width: 0.3, height: 1), CGRect(x: 0, y: 0.1, width: 0.9, height: 0.9),
    ])
    func pictureAlwaysCoversTheCard(character: CGRect) {
        for picture in [Self.picture, CGSize(width: 1920, height: 1080), CGSize(width: 600, height: 900)] {
            let frame = Self.placement(Self.outline(character), picture: picture).frame
            #expect(frame.minX <= 0.01 && frame.maxX >= Self.card.width - 0.01)
            #expect(frame.minY <= 0.01 && frame.maxY >= Self.card.height - 0.01)
        }
    }

    @Test func characterReachesAboveTheCard() {
        let placement = Self.placement(Self.character)

        #expect(placement.rise == 36)
        #expect(abs(placement.frame.minY + Self.character.bounds.minY * placement.frame.height + 36) < 0.01)
    }

    @Test func characterStandsRightOfTheMiddle() {
        let frame = Self.placement(Self.character).frame

        let centre = frame.minX + Self.character.bounds.midX * frame.width
        #expect(abs(centre - Self.card.width * HeroPlacement.characterPosition) < 0.01)
    }

    @Test func aHeadCutOffByThePictureStaysInside() {
        let cropped = Self.outline(CGRect(x: 0.6, y: 0, width: 0.3, height: 1))

        #expect(!cropped.canRise)
        #expect(Self.placement(cropped).rise == 0)
    }

    @Test func aCollageIsNotACharacter() {
        let collage = Self.outline(CGRect(x: 0, y: 0.02, width: 0.83, height: 0.98))

        #expect(!collage.isSingleCharacter)
        #expect(Self.placement(collage) == Self.placement(nil))
    }

    @Test func aRisingHeadIsNeverSlicedByTheCardEdge() {
        let pair = Self.outline(CGRect(x: 0.5, y: 0.03, width: 0.4, height: 0.97), head: 0.59...0.86)
        let narrow = CGSize(width: 408, height: 372)

        let placement = Self.placement(pair, card: narrow)

        #expect(placement.rise == 36)
        #expect(placement.frame.minX + 0.86 * placement.frame.width <= narrow.width)
        #expect(placement.frame.minX + 0.59 * placement.frame.width >= 0)
        #expect(Self.placement(pair, card: CGSize(width: 300, height: 372)).rise == 0)
    }

    @Test func aRisingHeadStaysClearOfTheSearchField() {
        let left = Self.outline(CGRect(x: 0.2, y: 0.03, width: 0.5, height: 0.97), head: 0.2...0.3)

        let placement = HeroPlacement(
            picture: Self.picture, character: left, card: Self.card, rise: 36, leading: 252)

        #expect(placement.rise == 36)
        #expect(placement.frame.minX + 0.2 * placement.frame.width >= 252)
    }

    @Test func outlineMeasuresTheBodyAndTheHead() throws {
        var rows: [ClosedRange<Int>?] = Array(repeating: nil, count: 10)
        rows[1] = 40...49
        rows[2] = 38...51
        for row in 3..<10 {
            rows[row] = 20...79
        }

        let outline = try #require(CharacterOutline(rows: rows, width: 100))

        #expect(outline.bounds == CGRect(x: 0.2, y: 0.1, width: 0.6, height: 0.9))
        #expect(outline.head == 0.38...0.52)
        #expect(CharacterOutline(rows: [nil, nil], width: 100) == nil)
    }

    @Test func aPlainPictureHasNoCharacter() throws {
        let context = try #require(
            CGContext(
                data: nil, width: 64, height: 32, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 64, height: 32))

        #expect(CharacterCutout.find(in: try #require(context.makeImage())) == nil)
    }

    @Test func featureRowFillsItsWidth() throws {
        let frames = FeatureRowLayout.frames(count: 4, width: 1000)

        #expect(abs(try #require(frames.last).maxX - 1000) < 0.01)
        #expect(Set(frames.map(\.height)).count == 1)
        #expect(FeatureRowLayout.frames(count: 0, width: 1000).isEmpty)
    }
}

struct LibraryItemPictureTests {
    private static func epic(_ title: String, banner: String? = nil) -> LibraryFeature.LibraryItem {
        .epic(
            EpicGame(
                appName: "App", namespace: "ns", catalogItemID: "id", title: title,
                cover: URL(string: "https://cdn1.epicgames.com/tall.jpg"), banner: banner.flatMap(URL.init),
                isInstalled: true))
    }

    @Test func knownEpicGamesBorrowOnlyTheirLargeArtFromSteam() {
        let game = Self.epic("Grand Theft Auto V")

        #expect(game.pictureAppID(.hero) == 271_590)
        #expect(game.pictureAppID(.logo) == 271_590)
        #expect(game.pictureAppID(.wide) == nil)
        #expect(game.steamAppID == nil)
    }

    @Test func otherEpicGamesUseEpicsPictures() {
        let game = Self.epic("Unknown Game", banner: "https://cdn1.epicgames.com/wide.jpg")

        #expect(game.pictureAppID(.hero) == nil)
        #expect(game.remotePicture(.hero)?.path() == "/wide.jpg")
        #expect(game.remotePicture(.cover)?.path() == "/tall.jpg")
        #expect(game.remotePicture(.logo) == nil)
        #expect(Self.epic("No Banner").remotePicture(.wide)?.path() == "/tall.jpg")
    }

    @Test func gamesNotInstalledHaveAPageToo() {
        let game = LibraryFeature.LibraryItem.notInstalled(OwnedSteamGame(appID: 730, name: "Shooter"))

        #expect(game.pageID.rawValue == "steam-app-730")
        #expect(!game.isInstalled)
    }
}
