import AppKit
import CoreModels
import SwiftUI

struct DiagnosticsView: View {
    @Environment(AppModel.self) private var model
    @Binding var selection: GameID?

    var body: some View {
        List(model.entries.filter { model.lastLaunches[$0.id] != nil }, selection: $selection) { entry in
            VStack(alignment: .leading) {
                Text(entry.displayName).font(.headline)
                StatusLabel(activity: model.activity(of: entry.id)).font(.caption)
            }
        }
        .overlay {
            if model.lastLaunches.isEmpty {
                ContentUnavailableView(
                    "No launches yet", systemImage: "stethoscope",
                    description: Text("Logs appear here after you play a game."))
            }
        }
        .navigationTitle("Diagnostics")
    }
}

struct LaunchLogView: View {
    @Environment(AppModel.self) private var model
    let game: GameID
    @State private var output = ""
    @State private var errors = ""

    var body: some View {
        if let launch = model.lastLaunches[game] {
            Form {
                Section {
                    LabeledContent("Result") { StatusLabel(activity: model.activity(of: game)) }
                    if let category = launch.outcome?.failureCategory {
                        LabeledContent("Problem type", value: category.rawValue)
                    }
                    Button("Show Logs in Finder") { NSWorkspace.shared.activateFileViewerSelecting([launch.logs]) }
                }
                Section("Program output (last \(LogTail.defaultLineCount) lines)") { LogText(text: output) }
                Section("Errors and Wine messages (last \(LogTail.defaultLineCount) lines)") { LogText(text: errors) }
            }
            .formStyle(.grouped)
            .task(id: launch) {
                output = await LogTail.lastLines(of: launch.logs.appending(path: "stdout.log"))
                errors = await LogTail.lastLines(of: launch.logs.appending(path: "stderr.log"))
            }
        } else {
            ContentUnavailableView("No launch yet", systemImage: "doc.text")
        }
    }
}

struct LogText: View {
    let text: String

    var body: some View {
        Text(text.isEmpty ? "Empty" : text)
            .font(.system(.caption, design: .monospaced))
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
