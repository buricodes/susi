import Foundation

enum RuntimeNaming {
    private static let bundledSuffix = ["Contents", "Resources", "wine"]

    static func displayName(for installation: URL) -> String {
        let components = installation.standardizedFileURL.pathComponents
        guard components.count > bundledSuffix.count, Array(components.suffix(bundledSuffix.count)) == bundledSuffix
        else {
            return installation.lastPathComponent
        }
        let bundle = components[components.count - bundledSuffix.count - 1]
        return bundle.hasSuffix(".app") ? String(bundle.dropLast(4)) : bundle
    }
}
