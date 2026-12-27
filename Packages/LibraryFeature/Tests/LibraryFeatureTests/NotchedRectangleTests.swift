import SwiftUI
import Testing

@testable import LibraryFeature

struct NotchedRectangleTests {
    private let rect = CGRect(x: 0, y: 0, width: 300, height: 200)
    private let notch = CGSize(width: 80, height: 40)

    @Test func leavesTheTopLeadingCornerEmptyForTheSearchField() {
        let path = NotchedRectangle(notch: notch).path(in: rect)

        #expect(!path.cgPath.contains(CGPoint(x: 40, y: 20)))
        #expect(path.cgPath.contains(CGPoint(x: 150, y: 20)))
        #expect(path.cgPath.contains(CGPoint(x: 40, y: 100)))
    }

    @Test func aRisingCharacterStaysOutOfTheNotch() {
        let path = RisenShape(rise: 30, cornerRadius: 20, notch: notch).path(in: rect)

        #expect(!path.cgPath.contains(CGPoint(x: 40, y: 20)))
        #expect(!path.cgPath.contains(CGPoint(x: 40, y: -10)))
        #expect(path.cgPath.contains(CGPoint(x: 150, y: -10)))
        #expect(path.cgPath.contains(CGPoint(x: 40, y: 100)))
    }
}
