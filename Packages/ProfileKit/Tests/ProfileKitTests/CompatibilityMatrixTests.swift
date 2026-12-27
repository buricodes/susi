import CoreModels
import Foundation
import ProfileKit
import Testing

struct CompatibilityMatrixTests {
    private static let repository = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../..").standardizedFileURL
    private static let page = repository.appending(path: "docs/COMPATIBILITY.md")
    private static let updating = ProcessInfo.processInfo.environment["SUSI_UPDATE_DOCS"] == "1"

    @Test func thePublishedListMatchesTheProfiles() throws {
        let validator = ProfileValidator(
            supportedRuntimes: [RuntimeID("wine")], testRecords: TestRecordLoader(root: Self.repository))
        let catalogue = ProfileCatalogue.load(from: Self.repository.appending(path: "Profiles"), validator: validator)
        let generated = CompatibilityMatrix.markdown(for: catalogue.profiles)
        if Self.updating {
            try Data(generated.utf8).write(to: Self.page)
        }
        let published = (try? String(contentsOf: Self.page, encoding: .utf8)) ?? ""
        #expect(published == generated, "docs/COMPATIBILITY.md is out of date: run make compatibility")
    }
}
