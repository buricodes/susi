import Foundation

public actor RedactedLogWriter {
    private static let newline = UInt8(ascii: "\n")

    private let url: URL
    private let handle: FileHandle
    private let redactor: any Redacting
    private var pendingLine = Data()

    public init(creating url: URL, redactor: any Redacting) throws {
        guard FileManager.default.createFile(atPath: url.path, contents: nil) else {
            throw DiagnosticsError.logFileUnavailable(path: url.path, reason: "file could not be created")
        }
        do {
            self.handle = try FileHandle(forWritingTo: url)
        } catch {
            throw DiagnosticsError.logFileUnavailable(path: url.path, reason: "\(error)")
        }
        self.url = url
        self.redactor = redactor
    }

    public func append(_ data: Data) throws {
        pendingLine.append(data)
        while let newlineIndex = pendingLine.firstIndex(of: Self.newline) {
            let line = pendingLine[pendingLine.startIndex...newlineIndex]
            try write(line)
            pendingLine.removeSubrange(pendingLine.startIndex...newlineIndex)
        }
    }

    public func finish() throws {
        if !pendingLine.isEmpty {
            try write(pendingLine)
            pendingLine.removeAll()
        }
        do {
            try handle.close()
        } catch {
            throw DiagnosticsError.logFileUnavailable(path: url.path, reason: "\(error)")
        }
    }

    private func write(_ line: Data) throws {
        let text = String(bytes: line, encoding: .utf8) ?? String(bytes: line, encoding: .isoLatin1) ?? ""
        do {
            try handle.write(contentsOf: Data(redactor.redact(text).utf8))
        } catch {
            throw DiagnosticsError.logFileUnavailable(path: url.path, reason: "\(error)")
        }
    }
}
