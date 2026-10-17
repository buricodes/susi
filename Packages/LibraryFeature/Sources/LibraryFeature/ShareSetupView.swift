import AppKit
import CoreModels
import SwiftUI
import UniformTypeIdentifiers

struct ShareSetupView: View {
    static let explanation =
        "Saves a draft profile and test record for this game as a zip, ready to fill in and send for review. "
        + "Nothing is uploaded."

    @Environment(AppModel.self) private var model
    let entry: LibraryEntry
    @State private var isSharing = false

    var body: some View {
        Section("What Worked") {
            if let run = entry.goodRun {
                LabeledContent(
                    "Last good run",
                    value: "\(GraphicsSettingsView.name(of: run.backend)), \(run.minutes) minutes, "
                        + run.endedAt.formatted(date: .abbreviated, time: .omitted))
            } else {
                Text("Susi remembers a setup once the game runs 10 minutes without freezing and then closes normally.")
                    .foregroundStyle(.secondary)
            }
            Button(isSharing ? "Saving…" : "Share Setup…") { share() }
                .disabled(isSharing)
            Text(Self.explanation).foregroundStyle(.secondary)
        }
    }

    private func share() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "Susi setup - \(entry.displayName).zip"
        panel.allowedContentTypes = [.zip]
        guard panel.runModal() == .OK, let destination = panel.url else {
            return
        }
        isSharing = true
        Task {
            if await model.shareSetup(of: entry.id, to: destination) {
                NSWorkspace.shared.activateFileViewerSelecting([destination])
            }
            isSharing = false
        }
    }
}
