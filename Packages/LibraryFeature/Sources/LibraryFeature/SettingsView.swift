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
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 18) {
                GlassPanel(title: "Where Susi looks for Wine") { foldersContent }
                GlassPanel(title: "D3DMetal") { d3dmetalContent }
            }
            GlassPanel(title: "Library") { libraryContent }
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
            HStack(spacing: 6) {
                Button("Add Folder…") { choose(.runtimeFolder) }
                Button("Remove") {
                    update(model.settings.runtimeSearchFolders.filter { $0 != selectedFolder })
                    selectedFolder = nil
                }
                .disabled(selectedFolder == nil)
            }
            .buttonStyle(.glass)
            .padding([.horizontal, .bottom], 6)
            Text("Subfolders and Wine app bundles are searched too.").foregroundStyle(Glass.muted)
                .padding([.horizontal, .bottom], 8)
        }
    }

    private func folderRow(_ folder: URL) -> some View {
        let isSelected = folder == selectedFolder
        return Button {
            selectedFolder = folder
        } label: {
            HStack(spacing: 8) {
                GlassIconView(.folder)
                Text(folder.path).font(Glass.mono).lineLimit(1).truncationMode(.middle)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 6)
            .frame(height: 26)
            .foregroundStyle(isSelected ? .white : Glass.ink)
            .background(isSelected ? Glass.accent : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var libraryContent: some View {
        GlassCheckbox(
            isOn: Binding(get: { !model.settings.hidesPopularGames }, set: { model.setShowsPopularGames($0) })
        ) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Show popular games").font(Glass.bold)
                Text("Names and cover art come from public store pages. Nothing about you is sent.")
                    .font(Glass.small).foregroundStyle(Glass.muted)
            }
        }
        .padding(8)
    }

    private var d3dmetalContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                GlassIconView(model.hasD3DMetal ? .done : .pending)
                Text(model.isImportingD3DMetal ? "Importing…" : model.hasD3DMetal ? "Imported" : "Not imported")
                    .font(Glass.bold)
                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .glassInset(fill: Glass.field)
            if model.isImportingD3DMetal {
                Text("Importing from the Game Porting Toolkit…")
                StripedProgress()
            }
            HStack(spacing: 6) {
                Button(model.hasD3DMetal ? "Import Again…" : "Import from Game Porting Toolkit…") { choose(.toolkit) }
                    .buttonStyle(.glass)
                    .disabled(model.isImportingD3DMetal)
                if let page = Self.toolkitPage {
                    Link("Apple’s download page", destination: page).foregroundStyle(Glass.accent)
                }
            }
            GlassHint(text: Self.d3dmetalExplanation)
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
            .font(Glass.body)
            .foregroundStyle(Glass.ink)
            .environment(\.colorScheme, .dark)
            .background(Wallpaper())
    }
}
