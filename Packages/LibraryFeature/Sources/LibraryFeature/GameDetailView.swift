import AppKit
import CoreModels
import LaunchKit
import SwiftUI

struct GameDetailView: View {
    static let steamGameNote =
        "Steam installs, updates and starts this game in its own Windows environment, with Steam's settings. "
        + "To remove it, uninstall it in Steam."

    @Environment(AppModel.self) private var model
    let game: GameID
    @State private var arguments = ""
    @State private var removal: AppModel.PendingRemoval?

    var body: some View {
        if let entry = model.entries.first(where: { $0.id == game }) {
            Form {
                Section {
                    LabeledContent("Status") { StatusLabel(activity: model.activity(of: game)) }
                    if let explanation = model.activity(of: game).explanation {
                        Text(explanation)
                    }
                    if case .failed(let message, let suggestions) = model.activity(of: game) {
                        Text(message)
                        ForEach(suggestions, id: \.self) { Label($0, systemImage: "lightbulb") }
                    }
                    LaunchFindingsView(findings: model.lastLaunches[game]?.findings ?? [])
                    TryAnotherSetupView(entry: entry)
                    PlayStopButton(game: game)
                }
                if let appID = entry.steamAppID {
                    Section("Game") {
                        LabeledContent("Folder", value: entry.gameFolder.path)
                        LabeledContent("Steam app", value: String(appID))
                        DetectedGameView(program: entry.executable)
                        launchOptionsField
                        PerformanceOverlayToggle(entry: entry)
                        D3DMetalNoteView(entry: entry)
                        Text(Self.steamGameNote).foregroundStyle(.secondary)
                    }
                    ShareSetupView(entry: entry)
                } else {
                    Section("Game") {
                        LabeledContent("Program", value: entry.executable.path)
                        DetectedGameView(program: entry.executable)
                        RuntimePicker(entry: entry)
                        launchOptionsField
                        PerformanceOverlayToggle(entry: entry)
                        D3DMetalNoteView(entry: entry)
                    }
                    GraphicsSettingsView(entry: entry)
                    WindowsComponentsView(entry: entry)
                    if game != SteamClient.gameID {
                        ShareSetupView(entry: entry)
                    }
                    PrefixBackupsView(game: game)
                }
                Section {
                    if let logs = model.lastLaunches[game]?.logs {
                        Button("Show Logs in Finder") { NSWorkspace.shared.activateFileViewerSelecting([logs]) }
                    }
                    Button("Show Saves in Finder") {
                        Task {
                            if let folder = await model.savesFolder(of: game) {
                                NSWorkspace.shared.open(folder)
                            }
                        }
                    }
                    ExportDiagnosticsButton(game: game, displayName: entry.displayName)
                    if entry.steamAppID == nil {
                        Button("Remove from Library…", role: .destructive) {
                            Task { removal = await model.prepareRemoval(of: game) }
                        }
                        .disabled(model.activity(of: game).isActive)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(entry.displayName)
            .task(id: game) { arguments = entry.arguments.joined(separator: " ") }
            .confirmationDialog(
                "Remove \(entry.displayName)?", isPresented: .constant(removal != nil), presenting: removal
            ) { pending in
                Button("Remove from Library") { confirm(pending, deletingPrefix: false) }
                if pending.prefixDeletion != nil {
                    Button("Remove and Delete Its Windows Environment", role: .destructive) {
                        confirm(pending, deletingPrefix: true)
                    }
                }
                Button("Cancel", role: .cancel) { removal = nil }
            } message: { pending in
                Text(removalMessage(for: pending))
            }
        } else {
            ContentUnavailableView("Game not found", systemImage: "questionmark")
        }
    }

    private var launchOptionsField: some View {
        TextField("Launch options", text: $arguments, prompt: Text("for example -windowed"))
            .onChange(of: arguments) {
                model.updateArguments(of: game, to: arguments.split(whereSeparator: \.isWhitespace).map(String.init))
            }
    }

    private func removalMessage(for pending: AppModel.PendingRemoval) -> String {
        guard let deletion = pending.prefixDeletion else {
            return "The game's files are not touched."
        }
        return "Deleting the Windows environment removes \(deletion.folder.path) and everything in it, including games "
            + "installed there, their saves and the environment's backups. This cannot be undone."
    }

    private func confirm(_ pending: AppModel.PendingRemoval, deletingPrefix: Bool) {
        removal = nil
        Task { await model.confirmRemoval(pending, deletingPrefix: deletingPrefix) }
    }
}
