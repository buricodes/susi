import RuntimeKit
import SwiftUI

struct RuntimesView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Form {
            Section("This Mac") {
                LabeledContent("Chip", value: model.host.chip)
                LabeledContent("macOS", value: model.host.macOSVersion)
                LabeledContent("Architecture", value: model.host.architecture.rawValue)
            }
            Section("Wine") {
                if model.runtimeStatuses.isEmpty {
                    Text("No Wine installation found. Add the folder that contains it in Settings.")
                }
                ForEach(model.runtimeStatuses, id: \.installation) { status in
                    HStack {
                        RuntimeStatusRow(status: status)
                        Spacer()
                        if model.settings.preferredRuntime == status.installation {
                            Label("In use", systemImage: "star.fill")
                        } else if case .healthy = status.health {
                            Button("Use This Runtime") { model.preferRuntime(status.installation) }
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Runtimes")
        .toolbar {
            Button("Refresh", systemImage: "arrow.clockwise") { Task { await model.refreshRuntimes() } }
                .keyboardShortcut("r", modifiers: [.command, .shift])
        }
    }
}

struct RuntimeStatusRow: View {
    let status: RuntimeManager.Status

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(status.installation.path).font(.caption).textSelection(.enabled)
            switch status.health {
            case .healthy(let info):
                Label(summary(of: info), systemImage: "checkmark.circle.fill")
            case .unhealthy(let error):
                Label(error.userMessage, systemImage: "xmark.octagon.fill")
                ForEach(error.suggestedActions, id: \.self) { Label($0.title, systemImage: "lightbulb").font(.caption) }
            }
        }
    }

    private func summary(of info: RuntimeInfo) -> String {
        let architectures = info.architectures.map(\.rawValue).sorted().joined(separator: ", ")
        return "Working: Wine \(info.version), \(architectures)"
    }
}
