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
    static let unrealDirect3D12Option = "-dx12"
    static let unrealGraphicsOptions: Set<String> = ["-dx11", "-dx12", "-d3d11", "-d3d12", "-vulkan", "-opengl"]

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

    public static func launchArguments(
        _ arguments: [String], engine: GameEngine?, backend: GraphicsBackend
    ) -> [String] {
        let chosen = arguments.contains { unrealGraphicsOptions.contains($0.lowercased()) }
        return engine == .unreal && backend == .d3dmetal && !chosen ? arguments + [unrealDirect3D12Option] : arguments
    }

    private static func components(for inspection: GameInspection) -> [WindowsComponentID] {
        (inspection.needsVisualCPlusPlus ? [.vcrun2022] : []) + (inspection.needsDotNet ? [.wineMono] : [])
    }
}
