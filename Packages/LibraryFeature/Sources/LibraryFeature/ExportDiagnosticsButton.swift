import AppKit
import CoreModels
import SwiftUI
import UniformTypeIdentifiers

struct ExportDiagnosticsButton: View {
    @Environment(AppModel.self) private var model
    let game: GameID
    let displayName: String
    @State private var isExporting = false

    var body: some View {
        Button(isExporting ? "Exporting Diagnostics…" : "Export Diagnostics…") {
            let panel = NSSavePanel()
            panel.nameFieldStringValue = "Susi diagnostics - \(displayName).zip"
            panel.allowedContentTypes = [.zip]
            guard panel.runModal() == .OK, let destination = panel.url else {
                return
            }
            isExporting = true
            Task {
                if await model.exportDiagnostics(of: game, to: destination) {
                    NSWorkspace.shared.activateFileViewerSelecting([destination])
                }
                isExporting = false
            }
        }
        .disabled(isExporting)
    }
}
