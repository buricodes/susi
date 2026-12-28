import Foundation
import Testing

@testable import LibraryFeature

struct ContactTests {
    @Test func writesAReviewAsAnEmail() throws {
        let address = try #require(Contact.review(stars: 4, note: "Fast + clear & easy", version: "1.2.3"))
        let items = try #require(URLComponents(url: address, resolvingAgainstBaseURL: false)?.queryItems)
        #expect(address.absoluteString.hasPrefix("mailto:buricodess@gmail.com?"))
        #expect(!address.absoluteString.contains("+"))
        #expect(items.map(\.name) == ["subject", "body"])
        #expect(items.map(\.value) == ["Susi review: 4 out of 5", "Fast + clear & easy\n\nSusi 1.2.3"])
    }

    @Test func startsAnEmptyEmailForAQuestion() {
        #expect(Contact.question?.absoluteString == "mailto:buricodess@gmail.com?subject=Question%20about%20Susi")
    }
}
