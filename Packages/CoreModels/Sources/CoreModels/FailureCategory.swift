public enum FailureCategory: String, CaseIterable, Codable, Sendable {
    case runtimeMissing
    case configurationError
    case missingDependency
    case knownIncompatibility
    case crash
    case unknown
}
