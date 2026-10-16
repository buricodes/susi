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
        let backend = inspection.graphicsAPIs.isEmpty ? nil : backends(for: inspection, available: available).first
        return SetupAdvice(backend: backend, components: components(for: inspection))
    }

    public static func backends(for inspection: GameInspection, available: Set<GraphicsBackend>) -> [GraphicsBackend] {
        let apis = inspection.graphicsAPIs
        let ranked: [GraphicsBackend] =
            if apis.contains(.direct3D11) {
                [.dxmt, .d3dmetal, .wined3d]
            } else if apis.contains(.direct3D12) {
                [.d3dmetal, .wined3d]
            } else if apis.isEmpty {
                [.dxmt, .wined3d, .d3dmetal]
            } else {
                [.wined3d]
            }
        return ranked.filter(available.contains)
    }

    public static func nextBackend(
        for inspection: GameInspection, available: Set<GraphicsBackend>, tried: [GraphicsBackend]
    ) -> GraphicsBackend? {
        backends(for: inspection, available: available).first { !tried.contains($0) }
    }

    private static func components(for inspection: GameInspection) -> [WindowsComponentID] {
        (inspection.needsVisualCPlusPlus ? [.vcrun2022] : []) + (inspection.needsDotNet ? [.wineMono] : [])
    }
}
