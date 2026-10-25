import RuntimeKit
import SwiftUI

struct RuntimesPage: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(spacing: 8) {
                RetroPanel(title: "Wine on this Mac", accessory: refreshButton) {
                    VStack(spacing: 0) {
                        ForEach(model.runtimeStatuses, id: \.installation) { row($0) }
                        if model.runtimeStatuses.isEmpty {
                            Text("No Wine found yet. Get one below, or add a folder that contains Wine in Preferences.")
                                .padding(.horizontal, 8).padding(.vertical, 12).frame(
                                    maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .well()
                    .padding(6)
                }
                RetroPanel(title: "Runtimes Susi offers") { OfferedRuntimes() }
                Spacer(minLength: 0)
            }
            VStack(spacing: 8) {
                if let status = selected {
                    RuntimeDetail(status: status)
                }
                RetroPanel(title: "This Mac") {
                    VStack(spacing: 0) {
                        DetailRow("Chip", model.host.chip, isFirst: true)
                        DetailRow("macOS", model.host.macOSVersion)
                        DetailRow("Architecture", model.host.architecture.rawValue)
                    }
                    .padding(.horizontal, 8).padding(.vertical, 4).well().padding(6)
                }
                Spacer(minLength: 0)
            }
            .frame(width: 340)
        }
    }

    private var selected: RuntimeManager.Status? {
        model.runtimeStatuses.first { $0.installation == navigator.selectedRuntime } ?? model.runtimeStatuses.first
    }

    private var refreshButton: some View {
        Button {
            Task { await model.refreshRuntimes() }
        } label: {
            HStack(spacing: 4) {
                PixelIconView(.refresh)
                Text("REFRESH")
            }
        }
        .buttonStyle(.plain)
        .keyboardShortcut("r", modifiers: [.command, .shift])
    }

    private func row(_ status: RuntimeManager.Status) -> some View {
        let isSelected = status.installation == selected?.installation
        return Button {
            navigator.selectedRuntime = status.installation
        } label: {
            HStack(spacing: 8) {
                PixelIconView(.chip)
                Text(RuntimeNaming.displayName(for: status.installation)).font(Retro.bold)
                Spacer()
                Rectangle().fill(Self.isHealthy(status) ? Retro.colour(of: .running) : Retro.colour(of: .bad))
                    .frame(width: 7, height: 7)
                Text(state(of: status))
            }
            .padding(.horizontal, 8)
            .frame(height: 30)
            .foregroundStyle(isSelected ? .white : Retro.ink)
            .background(isSelected ? Retro.teal : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func state(of status: RuntimeManager.Status) -> String {
        if model.settings.preferredRuntime == status.installation {
            return "In use"
        }
        return Self.isHealthy(status) ? "Working" : "Not working"
    }

    static func isHealthy(_ status: RuntimeManager.Status) -> Bool {
        if case .healthy = status.health { true } else { false }
    }
}

struct DetailRow: View {
    let key: String
    let value: String
    var isFirst = false
    var isMonospaced = false

    init(_ key: String, _ value: String, isFirst: Bool = false, monospaced: Bool = false) {
        self.key = key
        self.value = value
        self.isFirst = isFirst
        self.isMonospaced = monospaced
    }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(key).foregroundStyle(Retro.muted)
            Spacer()
            Text(value).font(isMonospaced ? Retro.mono : Retro.body).multilineTextAlignment(.trailing)
                .textSelection(.enabled)
        }
        .padding(.vertical, 4)
        .overlay(alignment: .top) {
            if !isFirst {
                Rectangle().fill(Retro.rule.opacity(0.5)).frame(height: 1)
            }
        }
    }
}

private struct RuntimeDetail: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let status: RuntimeManager.Status

    var body: some View {
        RetroPanel(title: RuntimeNaming.displayName(for: status.installation)) {
            VStack(alignment: .leading, spacing: 8) {
                VStack(spacing: 0) {
                    DetailRow("Location", status.installation.path, isFirst: true, monospaced: true)
                    facts
                }
                .padding(.horizontal, 8).padding(.vertical, 4).well()
                problems
            }
            .padding(8)
        }
    }

    @ViewBuilder
    private var facts: some View {
        switch status.health {
        case .healthy(let info):
            DetailRow("Wine version", info.version)
            DetailRow("Architecture", info.architectures.map(\.rawValue).sorted().joined(separator: ", "))
            if model.makeRuntime(status.installation).isCrossOverBased {
                DetailRow("DirectX 12", model.hasD3DMetal ? "D3DMetal" : "Not imported")
            }
            DetailRow("Used for games", model.settings.preferredRuntime == status.installation ? "Yes" : "No")
        case .unhealthy:
            DetailRow("Status", "Not working")
        }
    }

    @ViewBuilder
    private var problems: some View {
        switch status.health {
        case .healthy:
            if model.makeRuntime(status.installation).isCrossOverBased, !model.hasD3DMetal {
                RetroNotice(tone: .note) {
                    HStack {
                        Text("DirectX 12 needs D3DMetal.")
                        Spacer()
                        Button("Import…") { navigator.show(.preferences) }.buttonStyle(RetroButtonStyle(height: 22))
                    }
                }
            }
            if model.settings.preferredRuntime != status.installation {
                Button("Use This Runtime for Games") { model.preferRuntime(status.installation) }
                    .buttonStyle(RetroButtonStyle(isPrimary: true, height: 28))
            }
        case .unhealthy(let error):
            RetroNotice(tone: .error) {
                Text(error.userMessage).font(Retro.bold)
                ForEach(error.suggestedActions, id: \.self) { Text("• \($0.title)") }
            }
        }
    }
}
