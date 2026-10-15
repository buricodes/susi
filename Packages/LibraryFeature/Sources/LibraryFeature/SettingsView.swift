import SwiftUI
import UniformTypeIdentifiers

public struct SettingsView: View {
    static let d3dmetalExplanation =
        "D3DMetal is Apple's DirectX 12 translation from the Game Porting Toolkit. Download the toolkit's disk image "
        + "from developer.apple.com with your Apple ID, then choose it here. Susi checks Apple's signature and keeps a "
        + "copy only on this Mac. Runtimes built from CrossOver's source use it for DirectX 12 games."

    @Environment(AppModel.self) private var model
    private enum Choice {
        case runtimeFolder
        case toolkit

        var contentTypes: [UTType] {
            switch self {
            case .runtimeFolder: [.folder]
            case .toolkit: [.diskImage]
            }
        }
    }

    @State private var choice = Choice.runtimeFolder
    @State private var isChoosing = false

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
                Button("Add Folder…") { choose(.runtimeFolder) }
            } header: {
                Text("Where to look for Wine")
            } footer: {
                Text("Each folder, the folders inside it and Wine app bundles are searched.")
            }
            Section {
                LabeledContent("D3DMetal", value: model.hasD3DMetal ? "Imported" : "Not imported")
                HStack {
                    Button(model.hasD3DMetal ? "Import Again…" : "Import from Game Porting Toolkit…") {
                        choose(.toolkit)
                    }
                    .disabled(model.isImportingD3DMetal)
                    if model.isImportingD3DMetal {
                        ProgressView().controlSize(.small)
                    }
                }
            } header: {
                Text("DirectX 12")
            } footer: {
                Text(Self.d3dmetalExplanation)
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 480, minHeight: 300)
        .fileImporter(isPresented: $isChoosing, allowedContentTypes: choice.contentTypes) { result in
            guard case .success(let url) = result else {
                return
            }
            switch choice {
            case .runtimeFolder:
                update(model.settings.runtimeSearchFolders + [url])
            case .toolkit:
                Task { await model.importD3DMetal(from: url) }
            }
        }
    }

    private func choose(_ newChoice: Choice) {
        choice = newChoice
        isChoosing = true
    }

    private func update(_ folders: [URL]) {
        Task { await model.setRuntimeSearchFolders(folders) }
    }
}
