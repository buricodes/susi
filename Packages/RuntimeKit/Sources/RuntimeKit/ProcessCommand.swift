import Foundation

public struct ProcessCommand: Sendable, Equatable {
    public let executable: URL
    public let arguments: [String]
    public let environment: [String: String]
    public let workingDirectory: URL?

    public init(executable: URL, arguments: [String], environment: [String: String] = [:], workingDirectory: URL? = nil)
    {
        self.executable = executable
        self.arguments = arguments
        self.environment = environment
        self.workingDirectory = workingDirectory
    }
}

public struct ProcessResult: Sendable, Equatable {
    public let exitCode: Int32
    public let wasKilledBySignal: Bool
    public let standardOutput: String
    public let standardError: String

    public init(
        exitCode: Int32, wasKilledBySignal: Bool = false, standardOutput: String = "", standardError: String = ""
    ) {
        self.exitCode = exitCode
        self.wasKilledBySignal = wasKilledBySignal
        self.standardOutput = standardOutput
        self.standardError = standardError
    }
}
