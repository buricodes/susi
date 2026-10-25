import SwiftUI
import UniformTypeIdentifiers

public struct PreferencesPage: View {
    static let d3dmetalExplanation =
        "D3DMetal is Apple’s DirectX 12 translation from the Game Porting Toolkit, downloaded from developer.apple.com "
        + "with an Apple ID. Susi checks Apple’s signature and keeps a copy only on this Mac. Runtimes built from "
        + "CrossOver’s source use it for DirectX 12 games."
    static let toolkitPage = URL(string: "https://developer.apple.com/games/game-porting-toolkit/")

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

    @Environment(AppModel.self) private var model
    @State private var choice = Choice.runtimeFolder
    @State private var isChoosing = false
    @State private var selectedFolder: URL?

    public init() {}

    public var body: some View {
        HStack(alignment: .top, spacing: 8) {
            RetroPanel(title: "Where Susi looks for Wine") { foldersContent }
            RetroPanel(title: "D3DMetal") { d3dmetalContent }
        }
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

    private var foldersContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 0) {
                ForEach(model.settings.runtimeSearchFolders, id: \.self) { folder in
                    folderRow(folder)
                }
            }
            .well()
            .padding(6)
            HStack(spacing: 6) {
                Button("Add Folder…") { choose(.runtimeFolder) }
                Button("Remove") {
                    update(model.settings.runtimeSearchFolders.filter { $0 != selectedFolder })
                    selectedFolder = nil
                }
                .disabled(selectedFolder == nil)
            }
            .buttonStyle(.retro)
            .padding([.horizontal, .bottom], 6)
            Text("Subfolders and Wine app bundles are searched too.").foregroundStyle(Retro.muted)
                .padding([.horizontal, .bottom], 8)
        }
    }

    private func folderRow(_ folder: URL) -> some View {
        let isSelected = folder == selectedFolder
        return Button {
            selectedFolder = folder
        } label: {
            HStack(spacing: 8) {
                PixelIconView(.folder)
                Text(folder.path).font(Retro.mono).lineLimit(1).truncationMode(.middle)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 6)
            .frame(height: 26)
            .foregroundStyle(isSelected ? .white : Retro.ink)
            .background(isSelected ? Retro.teal : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var d3dmetalContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                PixelIconView(model.hasD3DMetal ? .done : .pending)
                Text(model.isImportingD3DMetal ? "Importing…" : model.hasD3DMetal ? "Imported" : "Not imported")
                    .font(Retro.bold)
                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .bevelled(.sunken, fill: Retro.field)
            if model.isImportingD3DMetal {
                Text("Importing from the Game Porting Toolkit…")
                StripedProgress(height: 14)
            }
            HStack(spacing: 6) {
                Button(model.hasD3DMetal ? "Import Again…" : "Import from Game Porting Toolkit…") { choose(.toolkit) }
                    .buttonStyle(.retro)
                    .disabled(model.isImportingD3DMetal)
                if let page = Self.toolkitPage {
                    Link("Apple’s download page", destination: page).foregroundStyle(Retro.teal)
                }
            }
            RetroHint(text: Self.d3dmetalExplanation)
        }
        .padding(8)
    }

    private func choose(_ newChoice: Choice) {
        choice = newChoice
        isChoosing = true
    }

    private func update(_ folders: [URL]) {
        Task { await model.setRuntimeSearchFolders(folders) }
    }
}

public struct PreferencesWindow: View {
    public init() {}

    public var body: some View {
        PreferencesPage()
            .padding(8)
            .frame(minWidth: 760, minHeight: 320)
            .font(Retro.body)
            .foregroundStyle(Retro.ink)
            .environment(\.colorScheme, .light)
            .background(Retro.face)
    }
}
