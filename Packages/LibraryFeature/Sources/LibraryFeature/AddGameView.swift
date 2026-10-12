import CoreModels
import SwiftUI
import UniformTypeIdentifiers

struct AddGameView: View {
    enum Source: String, CaseIterable, Identifiable {
        case installed = "Already installed"
        case installer = "Run an installer"

        var id: Self { self }
    }

    static let windowsProgram = UTType(filenameExtension: "exe") ?? .data

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let onAdd: (LibraryEntry) -> Void
    @State private var source = Source.installed
    @State private var program: URL?
    @State private var name = ""
    @State private var isChoosingFile = false
    @State private var installingGame: GameID?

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
                program = url
            }
        }
    }

    private func submit() {
        guard let program else {
            return
        }
        switch source {
        case .installed:
            if let entry = model.addGame(executable: program, displayName: name) {
                finish(entry)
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
