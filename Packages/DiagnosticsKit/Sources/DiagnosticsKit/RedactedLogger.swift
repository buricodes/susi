import os

public struct RedactedLogger: Sendable {
    private let logger: Logger
    private let redactor: any Redacting

    public init(subsystem: String, category: String, redactor: any Redacting) {
        self.logger = Logger(subsystem: subsystem, category: category)
        self.redactor = redactor
    }

    public func info(_ message: String) {
        let redacted = redactor.redact(message)
        logger.info("\(redacted, privacy: .public)")
    }

    public func error(_ message: String) {
        let redacted = redactor.redact(message)
        logger.error("\(redacted, privacy: .public)")
    }
}
