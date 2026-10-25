import LaunchKit
import SwiftUI

struct DetectedGameView: View {
    static let engineNames: [GameEngine: String] = [.unity: "Unity", .unreal: "Unreal Engine", .godot: "Godot"]
    static let interfaceNames: [GraphicsAPI: String] = [
        .direct3D9: "DirectX 9", .direct3D11: "DirectX 11", .direct3D12: "DirectX 12", .vulkan: "Vulkan",
        .openGL: "OpenGL",
    ]

    let program: URL
    @State private var inspection: GameInspection?

    var body: some View {
        let summary = inspection.map(Self.summary)
        Text(summary ?? "Looking…")
            .foregroundStyle(summary == nil || inspection.map(Self.isEmpty) == true ? Retro.muted : Retro.ink)
            .task(id: program) {
                let program = program
                inspection = await Task.detached { GameInspector.inspect(program) }.value
            }
    }

    static func isEmpty(_ inspection: GameInspection) -> Bool {
        inspection.engine == nil && inspection.graphicsAPIs.isEmpty
    }

    static func summary(of inspection: GameInspection) -> String {
        let parts =
            [inspection.engine.flatMap { engineNames[$0] }].compactMap { $0 }
            + inspection.graphicsAPIs.sorted().compactMap { interfaceNames[$0] }
        return parts.isEmpty ? "Nothing recognised" : parts.joined(separator: ", ")
    }
}
