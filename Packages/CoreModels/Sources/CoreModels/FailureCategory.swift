public enum FailureCategory: String, CaseIterable, Codable, Sendable {
    case runtimeMissing
    case configurationError
    case missingDependency
    case knownIncompatibility
    case crash
    case unknown

    public var title: String {
        switch self {
        case .runtimeMissing: "Runtime missing"
        case .configurationError: "Settings problem"
        case .missingDependency: "Missing Windows component"
        case .knownIncompatibility: "Known incompatibility"
        case .crash: "Crash"
        case .unknown: "Unknown problem"
        }
    }
}
