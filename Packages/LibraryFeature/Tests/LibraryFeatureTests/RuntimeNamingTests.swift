import Foundation
import Testing

@testable import LibraryFeature

struct RuntimeNamingTests {
    @Test(arguments: [
        ("/Users/testuser/Wine/wine-11.0-dxmt-exports", "wine-11.0-dxmt-exports"),
        ("/Users/testuser/Wine/Wine Stable.app/Contents/Resources/wine", "Wine Stable"),
        ("/Users/testuser/Wine/Wine Stable DXMT.app/Contents/Resources/wine/", "Wine Stable DXMT"),
    ])
    func namesRuntimesReadably(path: String, expected: String) {
        #expect(RuntimeNaming.displayName(for: URL(filePath: path)) == expected)
    }
}
