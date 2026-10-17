import SwiftUI

struct PerformanceOverlayToggle: View {
    static let note = "Apple's Metal overlay shows the frame rate in games drawn with DXMT, D3DMetal or Vulkan."
    static let steamNote = " It applies when Susi starts Steam for this game, and Steam's own window shows it too."

    @Environment(AppModel.self) private var model
    let entry: LibraryEntry

    var body: some View {
        Toggle(
            "Show Performance Overlay",
            isOn: Binding(
                get: { model.showsPerformanceOverlay(entry.id) },
                set: { model.setPerformanceOverlay($0, for: entry.id) }))
        Text(Self.note + (entry.steamAppID == nil ? "" : Self.steamNote)).font(.caption).foregroundStyle(.secondary)
    }
}
