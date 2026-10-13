import Foundation

enum CrashReport {
    static let wineCrashMarker = Data("wine: Unhandled".utf8)

    static func isPresent(in log: URL) -> Bool {
        guard let data = FileManager.default.contents(atPath: log.path) else {
            return false
        }
        return data.range(of: wineCrashMarker) != nil
    }
}
