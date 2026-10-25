import CoreModels
import LaunchKit
import RuntimeKit
import SwiftUI

struct GameInformationGroup: View {
    static let overlayNote = "Shows the frame rate in games drawn with DXMT, D3DMetal or Vulkan."
    static let steamOverlayNote = " Applies when Susi starts Steam for this game."
    static let steamGameNote = "Steam installs, updates and starts this game. To remove it, uninstall it in Steam."

    @Environment(AppModel.self) private var model
    let entry: LibraryEntry
    @State private var arguments = ""

    var body: some View {
        RetroGroup(title: "Game information") {
            Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 8) {
                if let appID = entry.steamAppID {
                    row("Install folder") { path(entry.gameFolder.path) }
                    row("Steam app number") { Text(String(appID)).monospacedDigit() }
                } else {
                    row("Windows program") { path(entry.executable.path) }
                }
                row("Detected technology") { DetectedGameView(program: entry.executable) }
                if entry.steamAppID == nil {
                    row("Wine") { runtimePicker }
                }
                row("Launch options") {
                    TextField("Launch options", text: $arguments, prompt: Text("For example -windowed"))
                        .retroField(monospaced: true)
                }
            }
            overlayToggle
            if model.backendInUse(by: entry) == .d3dmetal {
                RetroNotice(tone: .note) {
                    Text("This game uses D3DMetal").font(Retro.bold)
                    Text("Switch off frame generation in the game’s settings.")
                    Text("Unreal Engine games start with -dx12 unless you choose another option.")
                }
            }
            if entry.steamAppID != nil {
                Text(Self.steamGameNote).foregroundStyle(Retro.muted).fixedSize(horizontal: false, vertical: true)
            }
        }
        .task(id: entry.id) { arguments = entry.arguments.joined(separator: " ") }
        .onChange(of: arguments) {
            model.updateArguments(of: entry.id, to: arguments.split(whereSeparator: \.isWhitespace).map(String.init))
        }
    }

    private func row(_ label: String, @ViewBuilder value: () -> some View) -> some View {
        GridRow {
            Text(label).foregroundStyle(Retro.muted).frame(width: 128, alignment: .leading)
            value().frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func path(_ text: String) -> some View {
        Text(text).font(Retro.mono).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4).padding(.vertical, 2)
            .frame(maxWidth: .infinity, alignment: .leading).bevelled(.thin, fill: Retro.field)
    }

    private var overlayToggle: some View {
        RetroCheckbox(
            isOn: Binding(
                get: { model.showsPerformanceOverlay(entry.id) },
                set: { model.setPerformanceOverlay($0, for: entry.id) })
        ) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Performance overlay")
                Text(Self.overlayNote + (entry.steamAppID == nil ? "" : Self.steamOverlayNote)).foregroundStyle(
                    Retro.muted)
            }
        }
    }

    private var runtimePicker: some View {
        let defaultName = model.defaultRuntimeName.map { "Default (\($0))" } ?? "Default"
        let options =
            [RetroPicker<URL?>.Option(value: nil, label: defaultName)]
            + model.runtimeStatuses.map { .init(value: $0.installation, label: label(for: $0)) }
        return RetroPicker(
            title: "Wine",
            selection: Binding(get: { entry.runtimeInstallation }, set: { model.updateRuntime(of: entry.id, to: $0) }),
            options: options
        )
        .disabled(model.activity(of: entry.id).kind == .busy)
    }

    private func label(for status: RuntimeManager.Status) -> String {
        let name = RuntimeNaming.displayName(for: status.installation)
        switch status.health {
        case .healthy(let info): return "\(name), Wine \(info.version)"
        case .unhealthy: return "\(name), not working"
        }
    }
}
