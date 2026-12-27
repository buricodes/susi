public enum CompatibilityStatus: String, CaseIterable, Codable, Sendable {
    case verified
    case partiallyWorking
    case knownIssues
    case untested
    case incompatible
}
