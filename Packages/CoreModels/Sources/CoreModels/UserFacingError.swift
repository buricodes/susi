public protocol UserFacingError: Error, Sendable {
    var category: FailureCategory { get }
    var userMessage: String { get }
    var technicalDetail: String { get }
    var suggestedActions: [SuggestedAction] { get }
}

extension UserFacingError {
    public var suggestedActions: [SuggestedAction] {
        []
    }
}

public struct SuggestedAction: Hashable, Sendable {
    public let title: String

    public init(title: String) {
        self.title = title
    }
}
