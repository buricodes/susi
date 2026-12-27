import RuntimeKit
import SwiftUI

struct RuntimesPage: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                GlassPanel(title: "Wine on this Mac", accessory: refreshButton) {
                    VStack(spacing: 0) {
                        ForEach(model.runtimeStatuses, id: \.installation) { status in
                            GlassDivider()
                            row(status)
                            if status.installation == selected?.installation {
                                RuntimeDetail(status: status).padding(.bottom, 18)
                            }
                        }
                        if model.runtimeStatuses.isEmpty {
                            Text("No Wine found yet. Get one below, or add a folder that contains Wine in Preferences.")
                                .foregroundStyle(Glass.muted).frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                GlassPanel(title: "Runtimes Susi offers") { OfferedRuntimes() }
                GlassPanel(title: "This Mac") {
                    StatStrip(stats: [
                        Stat(title: "Chip", value: model.host.chip),
                        Stat(title: "macOS", value: model.host.macOSVersion),
                        Stat(title: "Architecture", value: model.host.architecture.rawValue),
                    ])
                }
            }
            .padding(.bottom, Glass.pageInsets.bottom)
        }
        .scrollIndicators(.hidden)
    }

    private var selected: RuntimeManager.Status? {
        model.runtimeStatuses.first { $0.installation == navigator.selectedRuntime }
            ?? model.runtimeStatuses.first { $0.installation == model.settings.preferredRuntime }
            ?? model.runtimeStatuses.first
    }

    private var refreshButton: some View {
        Button {
            Task { await model.refreshRuntimes() }
        } label: {
            Label("Refresh", systemImage: GlassIcon.refresh.symbol)
        }
        .buttonStyle(QuietButtonStyle())
        .keyboardShortcut("r", modifiers: [.command, .shift])
    }

    private func row(_ status: RuntimeManager.Status) -> some View {
        let isSelected = status.installation == selected?.installation
        return Button {
            withAnimation(Glass.motion) { navigator.selectedRuntime = status.installation }
        } label: {
            HStack(spacing: 12) {
                Text(RuntimeNaming.displayName(for: status.installation)).font(.system(size: 14, weight: .semibold))
                    .lineLimit(1)
                Spacer(minLength: 12)
                StatusDot(kind: Self.isHealthy(status) ? .running : .bad)
                Text(state(of: status)).foregroundStyle(Glass.muted)
                Image(systemName: "chevron.down").font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Glass.muted).rotationEffect(.degrees(isSelected ? 180 : 0))
            }
            .frame(height: 46)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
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
        HStack(alignment: .top, spacing: 18) {
            Text(key).foregroundStyle(Glass.muted)
            Spacer()
            Text(value).font(isMonospaced ? Glass.mono : Glass.body).multilineTextAlignment(.trailing)
                .textSelection(.enabled)
        }
        .padding(.vertical, 4)
        .overlay(alignment: .top) {
            if !isFirst {
                Rectangle().fill(Glass.rule.opacity(0.5)).frame(height: 1)
            }
        }
    }
}

private struct RuntimeDetail: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let status: RuntimeManager.Status

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(status.installation.path).font(Glass.mono).foregroundStyle(Glass.muted).textSelection(.enabled)
                .lineLimit(2).truncationMode(.middle)
            if case .healthy(let info) = status.health {
                StatStrip(stats: facts(info))
            }
            problems
        }
    }

    private func facts(_ info: RuntimeInfo) -> [Stat] {
        var facts = [
            Stat(title: "Wine version", value: info.version),
            Stat(title: "Architecture", value: info.architectures.map(\.rawValue).sorted().joined(separator: ", ")),
        ]
        if model.makeRuntime(status.installation).isCrossOverBased {
            facts.append(Stat(title: "DirectX 12", value: model.hasD3DMetal ? "D3DMetal" : "Not imported"))
        }
        return facts
    }

    @ViewBuilder
    private var problems: some View {
        switch status.health {
        case .healthy:
            if model.makeRuntime(status.installation).isCrossOverBased, !model.hasD3DMetal {
                GlassNotice(tone: .note) {
                    HStack {
                        Text("DirectX 12 needs D3DMetal.")
                        Spacer()
                        Button("Import…") { navigator.show(.preferences) }.buttonStyle(GlassButtonStyle(height: 22))
                    }
                }
            }
            if model.settings.preferredRuntime != status.installation {
                Button("Use for Games") { model.preferRuntime(status.installation) }
                    .buttonStyle(GlassButtonStyle(isPrimary: true, height: 34))
            }
        case .unhealthy(let error):
            GlassNotice(tone: .error) {
                Text(error.userMessage).font(Glass.bold)
                ForEach(error.suggestedActions, id: \.self) { Text("• \($0.title)") }
            }
        }
    }
}
