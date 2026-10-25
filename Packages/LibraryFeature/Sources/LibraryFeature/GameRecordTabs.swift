import CoreModels
import SwiftUI

struct GameWorkedTab: View {
    static let rememberNote =
        "Susi remembers a setup once the game runs 10 minutes without freezing and then closes normally."

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entry: LibraryEntry
    @State private var isSharing = false

    var body: some View {
        RetroGroup(title: "Last good run") {
            if let run = entry.goodRun {
                Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 6) {
                    GridRow {
                        Text("Graphics").foregroundStyle(Retro.muted).frame(width: 112, alignment: .leading)
                        Text(run.backend.displayName)
                    }
                    GridRow {
                        Text("Played").foregroundStyle(Retro.muted)
                        Text("\(run.minutes) minutes")
                    }
                    GridRow {
                        Text("Date").foregroundStyle(Retro.muted)
                        Text(run.endedAt.formatted(date: .abbreviated, time: .omitted))
                    }
                }
                .monospacedDigit()
            } else {
                RetroHint(text: Self.rememberNote)
            }
            Divider().overlay(Retro.rule)
            HStack(spacing: 10) {
                Button(isSharing ? "Saving…" : "Share Setup…") {
                    isSharing = true
                    Task {
                        await GameActions(model: model, navigator: navigator).shareSetup(of: entry)
                        isSharing = false
                    }
                }
                .buttonStyle(.retro)
                .disabled(isSharing)
                Text("Saves a draft profile and test record as a zip. Nothing is uploaded.").foregroundStyle(
                    Retro.muted)
            }
        }
        .frame(maxWidth: 560, alignment: .leading)
    }
}

struct GameFilesTab: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let entry: LibraryEntry

    var body: some View {
        let actions = GameActions(model: model, navigator: navigator)
        let hasLogs = actions.hasLogs(entry.id)
        RetroGroup(title: "Files") {
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
                GridRow {
                    Button("Show Logs") { actions.showLogs(entry.id) }.disabled(!hasLogs)
                    note(hasLogs ? "Opens the logs from the last launch." : "Available after a launch.")
                }
                GridRow {
                    Button("Show Saves") { actions.showSaves(entry.id) }
                    note("Opens the game’s save folder in Finder.")
                }
                GridRow {
                    Button("Export Diagnostics…") { Task { await actions.exportDiagnostics(of: entry) } }
                    note("A zip of redacted logs.")
                }
            }
            .buttonStyle(RetroButtonStyle(width: 160))
            Divider().overlay(Retro.rule)
            HStack(spacing: 12) {
                if entry.steamAppID == nil {
                    Button("Remove from Library…") { actions.askToRemove(entry.id) }
                        .buttonStyle(RetroButtonStyle(width: 160)).disabled(!actions.canRemove(entry))
                } else {
                    note("Steam games are removed by uninstalling them in Steam.")
                }
            }
        }
        .frame(maxWidth: 560, alignment: .leading)
    }

    private func note(_ text: String) -> some View {
        Text(text).foregroundStyle(Retro.muted)
    }
}
