import Foundation

public actor RuntimeManager {
    public struct Status: Sendable, Equatable {
        public let installation: URL
        public let health: RuntimeHealth
    }

    private let detector: WineRuntimeDetector
    private let makeRuntime: @Sendable (URL) -> any CompatibilityRuntime
    public private(set) var statuses: [Status] = []

    public init(
        detector: WineRuntimeDetector,
        makeRuntime: @escaping @Sendable (URL) -> any CompatibilityRuntime = { WineRuntime(installation: $0) }
    ) {
        self.detector = detector
        self.makeRuntime = makeRuntime
    }

    @discardableResult
    public func refresh() async -> [Status] {
        var refreshed: [Status] = []
        for installation in detector.installations() {
            refreshed.append(Status(installation: installation, health: await makeRuntime(installation).healthCheck()))
        }
        statuses = refreshed
        return refreshed
    }
}
