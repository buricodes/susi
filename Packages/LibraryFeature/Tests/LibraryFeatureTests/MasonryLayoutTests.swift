import Testing

@testable import LibraryFeature

struct MasonryLayoutTests {
    @Test func fitsAsManyColumnsAsTheWidthAllows() {
        let layout = MasonryLayout(minimumColumnWidth: 360, spacing: 18)

        #expect(layout.columnCount(for: 300) == 1)
        #expect(layout.columnCount(for: 738) == 2)
        #expect(layout.columnCount(for: 1_200) == 3)
    }

    @Test func survivesAnUnlimitedOrMissingWidth() {
        let layout = MasonryLayout(minimumColumnWidth: 360, spacing: 18)

        #expect(layout.columnCount(for: .infinity) == 2)
        #expect(layout.columnCount(for: .nan) == 2)
        #expect(layout.usableWidth(nil) == 738)
    }
}
