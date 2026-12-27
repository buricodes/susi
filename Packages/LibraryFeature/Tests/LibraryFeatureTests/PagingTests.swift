import Testing

@testable import LibraryFeature

struct PagingTests {
    @Test func pagesWrapAroundInBothDirections() {
        let items = Array(1...6)

        #expect(Paging.count(of: items, size: 4) == 2)
        #expect(Paging.page(0, of: items, size: 4) == [1, 2, 3, 4])
        #expect(Paging.page(1, of: items, size: 4) == [5, 6])
        #expect(Paging.page(2, of: items, size: 4) == Paging.page(0, of: items, size: 4))
        #expect(Paging.page(-1, of: items, size: 4) == Paging.page(1, of: items, size: 4))
    }

    @Test func nothingMakesOneEmptyPage() {
        #expect(Paging.page(3, of: [Int](), size: 4).isEmpty)
        #expect(Paging.count(of: [Int](), size: 4) == 1)
    }
}
