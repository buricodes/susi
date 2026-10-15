import RuntimeKit
import SwiftUI

struct RuntimesView: View {
    @Environment(AppModel.self) private var model
    @Binding var selection: URL?

    var body: some View {
        List(selection: $selection) {
            Section("Wine") {
                ForEach(model.runtimeStatuses, id: \.installation) { status in
                    RuntimeRow(status: status, isInUse: model.settings.preferredRuntime == status.installation)
                        .tag(status.installation)
                }
            }
        }
        .overlay {
            if model.runtimeStatuses.isEmpty {
                ContentUnavailableView(
                    "No Wine found", systemImage: "shippingbox",
                    description: Text("Add the folder that contains Wine in Settings."))
            }
        }
        .navigationTitle("Runtimes")
        .toolbar {
            Button("Refresh", systemImage: "arrow.clockwise") { Task { await model.refreshRuntimes() } }
                .keyboardShortcut("r", modifiers: [.command, .shift])
        }
    }
}

struct RuntimeRow: View {
    let status: RuntimeManager.Status
    let isInUse: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(RuntimeNaming.displayName(for: status.installation)).font(.headline)
            Group {
                if isInUse {
                    Label("In use", systemImage: "star.fill")
                } else if case .healthy = status.health {
                    Label("Working", systemImage: "checkmark.circle")
                } else {
                    Label("Not working", systemImage: "xmark.octagon")
                }
            }
            .font(.caption)
        }
    }
}

struct RuntimeDetailView: View {
    @Environment(AppModel.self) private var model
    let installation: URL?

    var body: some View {
        Form {
            if let status = model.runtimeStatuses.first(where: { $0.installation == installation }) {
                Section(RuntimeNaming.displayName(for: status.installation)) {
                    LabeledContent("Location") { Text(status.installation.path).textSelection(.enabled) }
                    health(of: status)
                }
            }
            Section("This Mac") {
                LabeledContent("Chip", value: model.host.chip)
                LabeledContent("macOS", value: model.host.macOSVersion)
                LabeledContent("Architecture", value: model.host.architecture.rawValue)
            }
        }
        .formStyle(.grouped)
    }

    @ViewBuilder
    private func health(of status: RuntimeManager.Status) -> some View {
        switch status.health {
        case .healthy(let info):
            LabeledContent("Status") { Label("Working", systemImage: "checkmark.circle.fill") }
            LabeledContent("Wine version", value: info.version)
            LabeledContent("Architecture", value: info.architectures.map(\.rawValue).sorted().joined(separator: ", "))
            if model.makeRuntime(status.installation).isCrossOverBased {
                LabeledContent("DirectX 12", value: model.hasD3DMetal ? "D3DMetal" : "Import D3DMetal in Settings")
            }
            if model.settings.preferredRuntime == status.installation {
                LabeledContent("Used for games") { Label("Yes", systemImage: "star.fill") }
            } else {
                Button("Use This Runtime for Games") { model.preferRuntime(status.installation) }
            }
        case .unhealthy(let error):
            LabeledContent("Status") { Label("Not working", systemImage: "xmark.octagon.fill") }
            Text(error.userMessage)
            ForEach(error.suggestedActions, id: \.self) { Label($0.title, systemImage: "lightbulb") }
        }
    }
}
