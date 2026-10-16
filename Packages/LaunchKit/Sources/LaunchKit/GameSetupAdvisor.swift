import CoreModels

public struct SetupAdvice: Sendable, Equatable {
    public let backend: GraphicsBackend?
    public let components: [WindowsComponentID]

    public init(backend: GraphicsBackend?, components: [WindowsComponentID]) {
        self.backend = backend
        self.components = components
    }
}

public enum GameSetupAdvisor {
    public static func advice(for inspection: GameInspection, available: Set<GraphicsBackend>) -> SetupAdvice {
        SetupAdvice(
            backend: backend(for: inspection.graphicsAPIs, available: available),
            components: components(for: inspection))
    }

    private static func backend(for apis: Set<GraphicsAPI>, available: Set<GraphicsBackend>) -> GraphicsBackend? {
        if apis.contains(.direct3D11), available.contains(.dxmt) {
            return .dxmt
        }
        if apis.contains(.direct3D12) {
            return available.contains(.d3dmetal) ? .d3dmetal : .wined3d
        }
        return apis.isEmpty ? nil : .wined3d
    }

    private static func components(for inspection: GameInspection) -> [WindowsComponentID] {
        (inspection.needsVisualCPlusPlus ? [.vcrun2022] : []) + (inspection.needsDotNet ? [.wineMono] : [])
    }
}
