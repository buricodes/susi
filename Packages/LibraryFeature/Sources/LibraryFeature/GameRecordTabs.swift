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
        GlassGroup(title: "Last good run") {
            if let run = entry.goodRun {
                Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 6) {
                    GridRow {
                        Text("Graphics").foregroundStyle(Glass.muted).frame(width: 112, alignment: .leading)
                        Text(run.backend.displayName)
                    }
                    GridRow {
                        Text("Played").foregroundStyle(Glass.muted)
                        Text("\(run.minutes) minutes")
                    }
                    GridRow {
                        Text("Date").foregroundStyle(Glass.muted)
                        Text(run.endedAt.formatted(date: .abbreviated, time: .omitted))
                    }
                }
                .monospacedDigit()
            } else {
                GlassHint(text: Self.rememberNote)
            }
            Divider().overlay(Glass.rule)
            HStack(spacing: 10) {
                Button(isSharing ? "Saving…" : "Share Setup…") {
                    isSharing = true
                    Task {
                        await GameActions(model: model, navigator: navigator).shareSetup(of: entry)
                        isSharing = false
                    }
                }
                .buttonStyle(.glass)
                .disabled(isSharing)
                Text("Saves a draft profile and test record as a zip. Nothing is uploaded.").foregroundStyle(
                    Glass.muted)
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
        GlassGroup(title: "Files") {
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
                GridRow {
                    Button("Show Logs") { actions.showLogs(entry.id) }.disabled(!hasLogs)
                    note(hasLogs ? "Opens the logs from the last launch." : "Available after a launch.")
                }
                GridRow {
                    Button(entry.kind == .app ? "Show App Files" : "Show Saves") { actions.showSaves(entry.id) }
                    note(
                        entry.kind == .app
                            ? "Opens the app’s own Windows folders in Finder."
                            : "Opens the game’s save folder in Finder.")
                }
                GridRow {
                    Button("Export Diagnostics…") { Task { await actions.exportDiagnostics(of: entry) } }
                    note("A zip of redacted logs.")
                }
            }
            .buttonStyle(GlassButtonStyle(width: 184))
            Divider().overlay(Glass.rule)
            HStack(spacing: 12) {
                if entry.steamAppID == nil {
                    Button("Remove from Library…") { actions.askToRemove(entry.id) }
                        .buttonStyle(GlassButtonStyle(width: 184)).disabled(!actions.canRemove(entry))
                } else {
                    note("Steam games are removed by uninstalling them in Steam.")
                }
            }
        }
        .frame(maxWidth: 560, alignment: .leading)
    }

    private func note(_ text: String) -> some View {
        Text(text).foregroundStyle(Glass.muted)
    }
}
