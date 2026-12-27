import Foundation

struct HeroPlacement: Equatable {
    static let characterPosition: CGFloat = 0.68
    static let spareHeightAbove: CGFloat = 0.3
    static let headMargin: CGFloat = 8

    let frame: CGRect
    let rise: CGFloat

    init(picture: CGSize, character: CharacterOutline?, card: CGSize, rise: CGFloat, leading: CGFloat = 0) {
        let single = character.flatMap { $0.isSingleCharacter ? $0 : nil }
        guard let single, single.canRise, rise > 0 else {
            self.init(resting: picture, character: single, card: card)
            return
        }
        let size = Self.size(of: picture, covering: card, height: (card.height + rise) / (1 - single.bounds.minY))
        let headWidth = (single.head.upperBound - single.head.lowerBound) * size.width
        guard leading + headWidth + Self.headMargin * 2 <= card.width else {
            self.init(resting: picture, character: single, card: card)
            return
        }
        let furthestRight = card.width - Self.headMargin - single.head.upperBound * size.width
        let furthestLeft = leading + Self.headMargin - single.head.lowerBound * size.width
        let left = max(furthestLeft, min(furthestRight, Self.left(of: single, size: size, card: card)))
        let origin = CGPoint(
            x: Self.covering(left, size: size, card: card), y: -rise - single.bounds.minY * size.height)
        self.init(frame: CGRect(origin: origin, size: size), rise: rise)
    }

    private init(frame: CGRect, rise: CGFloat) {
        self.frame = frame
        self.rise = rise
    }

    private init(resting picture: CGSize, character: CharacterOutline?, card: CGSize) {
        let size = Self.size(of: picture, covering: card, height: card.height)
        let left = character.map { Self.left(of: $0, size: size, card: card) } ?? (card.width - size.width) / 2
        let origin = CGPoint(
            x: Self.covering(left, size: size, card: card), y: (card.height - size.height) * Self.spareHeightAbove)
        self.init(frame: CGRect(origin: origin, size: size), rise: 0)
    }

    private static func size(of picture: CGSize, covering card: CGSize, height: CGFloat) -> CGSize {
        let scale = max(card.width / max(picture.width, 1), height / max(picture.height, 1))
        return CGSize(width: picture.width * scale, height: picture.height * scale)
    }

    private static func left(of character: CharacterOutline, size: CGSize, card: CGSize) -> CGFloat {
        card.width * characterPosition - character.bounds.midX * size.width
    }

    private static func covering(_ left: CGFloat, size: CGSize, card: CGSize) -> CGFloat {
        min(0, max(card.width - size.width, left))
    }
}
