import CoreModels
import LaunchKit
import SwiftUI
import UniformTypeIdentifiers

struct AddGameView: View {
    enum Source: String, CaseIterable, Identifiable {
        case installed = "Already installed"
        case installer = "Run an installer"

        var id: Self { self }
    }

    static let windowsProgram = UTType(filenameExtension: "exe") ?? .data
    static let installedGameNote =
        "This looks like a game that is already installed, so it will be added directly instead of run as an installer."
    static let thirtyTwoBitWarning =
        "This is a 32 bit Windows program. Many of these crash or hang in Wine on macOS today, so it may not work."

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let onAdd: (LibraryEntry) -> Void
    @State private var source = Source.installed
    @State private var program: URL?
    @State private var name = ""
    @State private var isChoosingFile = false
    @State private var installingGame: GameID?
    @State private var programInfo: WindowsExecutableInfo?
    @State private var switchedToInstalled = false

    var body: some View {
        Group {
            if let progress = model.installProgress {
                InstallProgressView(progress: progress)
            } else {
                form
            }
        }
        .frame(minWidth: 460, minHeight: 220)
        .interactiveDismissDisabled(model.installProgress != nil)
        .onChange(of: model.installProgress == nil) { _, finished in
            guard finished, let game = installingGame else {
                return
            }
            installingGame = nil
            if let entry = model.entries.first(where: { $0.id == game }) {
                finish(entry)
            }
        }
    }

    private var form: some View {
        Form {
            Picker("Source", selection: $source) {
                ForEach(Source.allCases) { Text($0.rawValue) }
            }
            .pickerStyle(.segmented)
            LabeledContent(source == .installed ? "Game program" : "Installer") {
                Button(program?.lastPathComponent ?? "Choose .exe file…") { isChoosingFile = true }
            }
            TextField("Name", text: $name)
            if switchedToInstalled, source == .installed {
                Label(Self.installedGameNote, systemImage: "info.circle")
            }
            if programInfo?.architecture == .x86 {
                Label(Self.thirtyTwoBitWarning, systemImage: "exclamationmark.triangle")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Add Game")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(source == .installed ? "Add" : "Install") { submit() }
                    .disabled(program == nil || name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .fileImporter(isPresented: $isChoosingFile, allowedContentTypes: [Self.windowsProgram]) {
            if case .success(let url) = $0 {
                choose(url)
            }
        }
    }

    private func choose(_ url: URL) {
        program = url
        let info = WindowsExecutableInspector.inspect(url)
        programInfo = info
        switchedToInstalled = false
        if source == .installer, info.isInstalledGame {
            source = .installed
            switchedToInstalled = true
        }
    }

    private func submit() {
        guard let program else {
            return
        }
        switch source {
        case .installed:
            Task {
                if let entry = await model.addGame(executable: program, displayName: name) {
                    finish(entry)
                }
            }
        case .installer:
            model.installGame(installer: program, displayName: name)
            installingGame = model.installProgress?.gameID
        }
    }

    private func finish(_ entry: LibraryEntry) {
        onAdd(entry)
        dismiss()
    }
}
