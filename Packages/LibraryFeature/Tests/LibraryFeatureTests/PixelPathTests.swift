import SwiftUI
import Testing

@testable import LibraryFeature

struct PixelPathTests {
    @Test func drawsARectangleFromRelativeAndAbsoluteMoves() throws {
        let path = try #require(PixelPath.parse("M2 3h12v8H2z"))
        #expect(path.boundingRect == CGRect(x: 2, y: 3, width: 12, height: 8))
    }

    @Test func treatsNumbersAfterAMoveAsLines() throws {
        let path = try #require(PixelPath.parse("M6 1.5h4v6h3L8 12.5 3 7.5h3z"))
        #expect(path.boundingRect == CGRect(x: 3, y: 1.5, width: 10, height: 11))
    }

    @Test func readsCompactDecimalsAndNegativeNumbers() throws {
        let path = try #require(PixelPath.parse("M10 3.5l2.8-.8 2.4 10-2.8.8z"))
        #expect(abs(path.boundingRect.maxX - 15.2) < 0.001)
        #expect(abs(path.boundingRect.minY - 2.7) < 0.001)
    }

    @Test func startsANewShapeAfterClosingOne() throws {
        let path = try #require(PixelPath.parse("M2 2h5v5H2zM9 9h5v5H9z"))
        #expect(path.boundingRect == CGRect(x: 2, y: 2, width: 12, height: 12))
    }

    @Test(arguments: ["M2 3a5 5 0 1 1 2 2", "M2", "h4", "M2 3h"])
    func rejectsUnsupportedOrIncompleteData(data: String) {
        #expect(PixelPath.parse(data) == nil)
    }
}
