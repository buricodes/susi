import SwiftUI
import UniformTypeIdentifiers

struct AddGameView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let onAdd: (LibraryEntry) -> Void
    @State private var executable: URL?
    @State private var name = ""
    @State private var isChoosingFile = false

    var body: some View {
        Form {
            LabeledContent("Program") {
                Button(executable?.lastPathComponent ?? "Choose .exe file…") { isChoosingFile = true }
            }
            TextField("Name", text: $name)
        }
        .formStyle(.grouped)
        .frame(minWidth: 420)
        .navigationTitle("Add Game")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Add") { add() }
                    .disabled(executable == nil || name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .fileImporter(isPresented: $isChoosingFile, allowedContentTypes: [UTType(filenameExtension: "exe") ?? .data]) {
            if case .success(let url) = $0 {
                executable = url
                if name.isEmpty {
                    name = url.deletingPathExtension().lastPathComponent
                }
            }
        }
    }

    private func add() {
        guard let executable, let entry = model.addGame(executable: executable, displayName: name) else {
            return
        }
        onAdd(entry)
        dismiss()
    }
}
