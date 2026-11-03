import Foundation

public actor RedactedLogWriter {
    public static let defaultByteLimit = 64 * 1_048_576
    private static let newline = UInt8(ascii: "\n")

    private let url: URL
    private let handle: FileHandle
    private let redactor: any Redacting
    private let byteLimit: Int
    private var pendingLine = Data()
    private var writtenBytes = 0
    private var isTruncated = false
    private var isFinished = false

    public init(creating url: URL, redactor: any Redacting, byteLimit: Int = defaultByteLimit) throws {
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
        self.byteLimit = byteLimit
    }

    public func append(_ data: Data) throws {
        guard !isTruncated, !isFinished else {
            return
        }
        pendingLine.append(data)
        guard let lastNewline = pendingLine.lastIndex(of: Self.newline) else {
            if pendingLine.count > byteLimit {
                try truncate()
            }
            return
        }
        let completeLines = pendingLine[...lastNewline]
        pendingLine = Data(pendingLine[pendingLine.index(after: lastNewline)...])
        try write(redacted(completeLines))
    }

    public func finish() throws {
        guard !isFinished else {
            return
        }
        isFinished = true
        if !pendingLine.isEmpty && !isTruncated {
            try write(redacted(pendingLine))
            pendingLine.removeAll()
        }
        do {
            try handle.close()
        } catch {
            throw DiagnosticsError.logFileUnavailable(path: url.path, reason: "\(error)")
        }
    }

    private func redacted(_ text: Data) -> String {
        redactor.redact(String(logData: text))
    }

    private func write(_ text: String) throws {
        let bytes = Data(text.utf8)
        guard writtenBytes + bytes.count <= byteLimit else {
            try truncate()
            return
        }
        writtenBytes += bytes.count
        try writeToFile(bytes)
    }

    private func truncate() throws {
        isTruncated = true
        pendingLine.removeAll()
        try writeToFile(Data("[Log stopped here: it reached the \(byteLimit / 1_048_576) MB limit]\n".utf8))
    }

    private func writeToFile(_ bytes: Data) throws {
        do {
            try handle.write(contentsOf: bytes)
        } catch {
            throw DiagnosticsError.logFileUnavailable(path: url.path, reason: "\(error)")
        }
    }
}
