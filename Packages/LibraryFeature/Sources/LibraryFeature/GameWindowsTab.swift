import CoreModels
import LaunchKit
import PrefixKit
import SwiftUI

struct GameWindowsTab: View {
    static let componentsNote =
        "Components you turn on are downloaded from Microsoft or WineHQ, checked and installed at the next start. "
        + "Only turn one on if the program asks for it."

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entry: LibraryEntry
    @State private var backups: [PrefixBackup] = []

    var body: some View {
        let isBusy = model.activity(of: entry.id).isActive
        Group {
            GlassGroup(title: "Windows components") {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(WindowsComponentID.allCases, id: \.self) { component in
                        GlassCheckbox(isOn: binding(for: component)) { Text(component.displayName) }
                    }
                }
                .disabled(isBusy)
                GlassHint(text: Self.componentsNote)
            }
            WindowsToolsGroup(game: entry.id)
            GlassGroup(title: "Windows environment") {
                backupList(isBusy: isBusy)
                HStack(spacing: 6) {
                    Button("Back Up Now") { Task { await model.backUp(entry.id) } }
                    Button("Repair…") { navigator.dialog = .repair(entry.id) }
                }
                .buttonStyle(.glass)
                .disabled(isBusy)
                GlassHint(text: backupNote)
            }
            .task(id: model.activity(of: entry.id)) { backups = await model.backups(of: entry.id) }
        }
    }

    private var backupNote: String {
        switch entry.kind {
        case .game: "A backup keeps the game’s Windows settings, not its files or saves."
        case .app: "A backup keeps the app’s Windows settings, not its files."
        }
    }

    private func backupList(isBusy: Bool) -> some View {
        VStack(spacing: 0) {
            GlassColumnHeader(title: "Backups")
            ForEach(backups) { backup in
                HStack {
                    Text(backup.createdAt.formatted(date: .abbreviated, time: .shortened)).monospacedDigit()
                    Spacer()
                    Button("Restore…") {
                        Task {
                            if let request = await model.prepareRestore(of: backup, for: entry.id) {
                                navigator.dialog = .restore(request)
                            }
                        }
                    }
                    .buttonStyle(GlassButtonStyle(height: 20))
                    .disabled(isBusy)
                }
                .padding(.leading, 6)
                .padding(.trailing, 4)
                .frame(height: 28)
            }
            if backups.isEmpty {
                Text("No backups yet.").foregroundStyle(Glass.muted).padding(.horizontal, 6).padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func binding(for component: WindowsComponentID) -> Binding<Bool> {
        Binding(
            get: { entry.components?.contains(component) == true },
            set: { isOn in
                let others = (entry.components ?? []).filter { $0 != component }
                model.updateComponents(of: entry.id, to: isOn ? others + [component] : others)
            })
    }
}

private struct WindowsToolsGroup: View {
    @Environment(AppModel.self) private var model
    @State private var opening: WindowsTool?
    let game: GameID

    var body: some View {
        GlassGroup(title: "Windows tools") {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(WindowsTool.allCases) { tool in
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tool.title)
                            Text(tool.explanation).font(Glass.small).foregroundStyle(Glass.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        Button(opening == tool ? "Opening…" : "Open") {
                            opening = tool
                            Task {
                                await model.open(tool, for: game)
                                opening = nil
                            }
                        }
                        .buttonStyle(.glass)
                        .disabled(opening != nil)
                        .accessibilityLabel("Open \(tool.title)")
                        .fixedSize()
                    }
                }
            }
        }
    }
}
