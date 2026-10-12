import SwiftUI

public struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var isChoosingFolder = false

    public init() {}

    public var body: some View {
        Form {
            Section {
                ForEach(model.settings.runtimeSearchFolders, id: \.self) { folder in
                    HStack {
                        Text(folder.path).textSelection(.enabled)
                        Spacer()
                        Button("Remove", systemImage: "minus.circle") {
                            update(model.settings.runtimeSearchFolders.filter { $0 != folder })
                        }
                        .labelStyle(.iconOnly)
                    }
                }
                Button("Add Folder…") { isChoosingFolder = true }
            } header: {
                Text("Where to look for Wine")
            } footer: {
                Text("Each folder, the folders inside it and Wine app bundles are searched.")
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 480, minHeight: 300)
        .fileImporter(isPresented: $isChoosingFolder, allowedContentTypes: [.folder]) {
            if case .success(let folder) = $0 {
                update(model.settings.runtimeSearchFolders + [folder])
            }
        }
    }

    private func update(_ folders: [URL]) {
        Task { await model.setRuntimeSearchFolders(folders) }
    }
}
