public enum WindowsComponentID: String, CaseIterable, Codable, Sendable {
    case vcrun2022

    public var displayName: String {
        switch self {
        case .vcrun2022: "Microsoft Visual C++ Runtime"
        }
    }
}
