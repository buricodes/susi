import CoreModels
import LaunchKit
import SwiftUI
import UniformTypeIdentifiers

struct AddGameDialog: View {
    enum Source: CaseIterable {
        case installed
        case installer

        var title: String {
            switch self {
            case .installed: "Already installed"
            case .installer: "Run an installer"
            }
        }
    }

    static let windowsProgram = UTType(filenameExtension: "exe") ?? .data
    static let installedGameNote = "This is an installed game, not an installer. Susi adds it directly instead."
    static let thirtyTwoBitWarning = "This is a 32 bit program. 32 bit programs often crash or hang in Wine on macOS."

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @State private var source = Source.installed
    @State private var program: URL?
    @State private var name = ""
    @State private var isChoosingFile = false
    @State private var programInfo: WindowsExecutableInfo?
    @State private var switchedToInstalled = false

    var body: some View {
        RetroDialog(
            title: "Add Game", width: 520,
            buttons: [
                RetroDialogButton(label: "Cancel") { navigator.dialog = nil },
                RetroDialogButton(
                    label: source == .installed ? "Add" : "Install", isPrimary: true, isEnabled: canSubmit
                ) {
                    submit()
                },
            ],
            isClosable: true
        ) {
            VStack(alignment: .leading, spacing: 12) {
                RetroGroup(title: "Kind") {
                    HStack(spacing: 24) {
                        ForEach(Source.allCases, id: \.self) { kind in
                            RetroChoice(label: kind.title, isSelected: source == kind) { pick(kind) }
                        }
                    }
                }
                Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 8) {
                    GridRow {
                        Text(source == .installed ? "Windows program" : "Installer").frame(
                            width: 110, alignment: .leading)
                        Text(program?.path ?? "No file chosen").font(Retro.mono).lineLimit(1).truncationMode(.head)
                            .foregroundStyle(program == nil ? Retro.disabled : Retro.ink)
                            .padding(.horizontal, 6).frame(maxWidth: .infinity, minHeight: 22, alignment: .leading)
                            .bevelled(.sunken, fill: Retro.field)
                        Button("Choose…") { isChoosingFile = true }.buttonStyle(RetroButtonStyle(height: 22))
                    }
                    GridRow {
                        Text("Name")
                        TextField("Name", text: $name, prompt: Text("Game name")).retroField().gridCellColumns(2)
                    }
                }
                if switchedToInstalled, source == .installed {
                    RetroNotice(tone: .note) { Text(Self.installedGameNote) }
                }
                if programInfo?.architecture == .x86 {
                    RetroNotice(tone: .warning) { Text(Self.thirtyTwoBitWarning) }
                }
            }
            .padding(12)
        }
        .fileImporter(isPresented: $isChoosingFile, allowedContentTypes: [Self.windowsProgram]) {
            if case .success(let url) = $0 {
                choose(url)
            }
        }
    }

    private var canSubmit: Bool {
        program != nil && !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func pick(_ kind: Source) {
        source = kind
        switchedToInstalled = false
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
                    navigator.dialog = nil
                    navigator.open(entry.id)
                }
            }
        case .installer:
            navigator.dialog = nil
            model.installGame(installer: program, displayName: name)
        }
    }
}
