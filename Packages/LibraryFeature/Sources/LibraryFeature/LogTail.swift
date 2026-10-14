import DiagnosticsKit
import Foundation

enum LogTail {
    static let defaultLineCount = 200

    static func lastLines(of url: URL, count: Int = defaultLineCount) async -> String {
        await Task.detached {
            guard let data = FileManager.default.contents(atPath: url.path) else {
                return ""
            }
            return String(logData: data).split(separator: "\n", omittingEmptySubsequences: false).suffix(count).joined(
                separator: "\n")
        }.value
    }
}
