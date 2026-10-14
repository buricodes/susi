import SwiftUI

struct InstallProgressView: View {
    @Environment(AppModel.self) private var model
    let progress: AppModel.InstallProgress
    @State private var chosen: URL?
    @State private var isChoosingFile = false

    var body: some View {
        Form {
            Section(progress.displayName) {
                stage
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Installing")
    }

    @ViewBuilder
    private var stage: some View {
        switch progress.stage {
        case .downloading:
            busy("Downloading the installer…")
        case .settingUp:
            busy("Setting up a new Windows environment…")
        case .unpacking:
            busy("Unpacking the installer’s files. Large games can take a minute or two.")
        case .installing:
            busy("The installer is running. Follow its steps in its own window.")
        case .choosingProgram(let candidates, let driveC):
            choose(from: candidates, in: driveC)
        case .failed(let message):
            Label(message, systemImage: "xmark.octagon.fill")
            Button("Close") { Task { await model.cancelInstall() } }
        }
    }

    private func busy(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                ProgressView().controlSize(.small)
                Text(text)
            }
            Button("Cancel Installation", role: .destructive) { Task { await model.cancelInstall() } }
        }
    }

    @ViewBuilder
    private func choose(from candidates: [URL], in driveC: URL) -> some View {
        Text(
            candidates.isEmpty
                ? "No new program was found. Choose the game's program." : "Which program starts the game?")
        Picker("Program", selection: $chosen) {
            ForEach(candidates, id: \.self) { Text($0.lastPathComponent).tag(Optional($0)) }
        }
        .pickerStyle(.radioGroup)
        .labelsHidden()
        HStack {
            Button("Choose Another…") { isChoosingFile = true }
            Spacer()
            Button("Cancel and Remove", role: .destructive) { Task { await model.cancelInstall() } }
            Button("Add Game") { add(chosen) }
                .disabled(chosen == nil)
                .keyboardShortcut(.defaultAction)
        }
        .fileImporter(isPresented: $isChoosingFile, allowedContentTypes: [AddGameView.windowsProgram]) {
            if case .success(let url) = $0 {
                add(url)
            }
        }
        .fileDialogDefaultDirectory(driveC)
    }

    private func add(_ program: URL?) {
        if let program {
            Task { await model.finishInstall(choosing: program) }
        }
    }
}
