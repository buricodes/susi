import DiagnosticsKit
import Foundation

enum FileTail {
    static func text(of file: URL, maximumBytes: Int) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: file) else {
            return nil
        }
        defer { try? handle.close() }
        guard let size = try? handle.seekToEnd() else {
            return nil
        }
        let start = size > UInt64(maximumBytes) ? size - UInt64(maximumBytes) : 0
        guard (try? handle.seek(toOffset: start)) != nil, let data = try? handle.read(upToCount: maximumBytes) else {
            return nil
        }
        return String(logData: data)
    }
}
