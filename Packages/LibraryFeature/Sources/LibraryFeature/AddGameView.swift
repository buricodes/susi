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
    static let installerPackage = UTType(filenameExtension: WindowsInstallerPackage.fileExtension) ?? .data
    static let installedGameNote = "This is an installed game, not an installer. Susi adds it directly instead."
    static let thirtyTwoBitWarning = "This is a 32 bit program. 32 bit programs often crash or hang in Wine on macOS."

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let kind: ProgramKind
    @State private var source: Source
    @State private var program: URL?
    @State private var name = ""
    @State private var isChoosingFile = false
    @State private var programInfo: WindowsExecutableInfo?
    @State private var switchedToInstalled = false

    init(kind: ProgramKind) {
        self.kind = kind
        _source = State(initialValue: kind == .app ? .installer : .installed)
    }

    var body: some View {
        GlassDialog(
            title: kind.addTitle, width: 520,
            buttons: [
                GlassDialogButton(label: "Cancel") { navigator.dialog = nil },
                GlassDialogButton(
                    label: source == .installed ? "Add" : "Install", isPrimary: true, isEnabled: canSubmit
                ) {
                    submit()
                },
            ],
            isClosable: true
        ) {
            VStack(alignment: .leading, spacing: 12) {
                GlassGroup(title: "Kind") {
                    HStack(spacing: 24) {
                        ForEach(Source.allCases, id: \.self) { choice in
                            GlassChoice(label: choice.title, isSelected: source == choice) { pick(choice) }
                        }
                    }
                }
                Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 8) {
                    GridRow {
                        Text(source == .installed ? "Windows program" : "Installer").frame(
                            width: 110, alignment: .leading)
                        Text(program?.path ?? "No file chosen").font(Glass.mono).lineLimit(1).truncationMode(.head)
                            .foregroundStyle(program == nil ? Glass.faint : Glass.ink)
                            .padding(.horizontal, 6).frame(maxWidth: .infinity, minHeight: 22, alignment: .leading)
                            .glassInset(fill: Glass.field)
                        Button("Choose…") { isChoosingFile = true }.buttonStyle(GlassButtonStyle(height: 22))
                    }
                    GridRow {
                        Text("Name")
                        TextField("Name", text: $name, prompt: Text(kind == .app ? "App name" : "Game name"))
                            .glassField().gridCellColumns(2)
                    }
                }
                if switchedToInstalled, source == .installed {
                    GlassNotice(tone: .note) { Text(Self.installedGameNote) }
                }
                if programInfo?.architecture == .x86 {
                    GlassNotice(tone: .warning) { Text(Self.thirtyTwoBitWarning) }
                }
            }
            .padding(12)
        }
        .fileImporter(isPresented: $isChoosingFile, allowedContentTypes: allowedFiles) {
            if case .success(let url) = $0 {
                choose(url)
            }
        }
    }

    private var allowedFiles: [UTType] {
        source == .installer ? [Self.windowsProgram, Self.installerPackage] : [Self.windowsProgram]
    }

    private var canSubmit: Bool {
        program != nil && !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func pick(_ choice: Source) {
        source = choice
        if let program, !allowedFiles.contains(UTType(filenameExtension: program.pathExtension) ?? .data) {
            self.program = nil
            programInfo = nil
        }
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
                if let entry = await model.addGame(executable: program, displayName: name, kind: kind) {
                    navigator.dialog = nil
                    navigator.open(entry.id, kind: kind)
                }
            }
        case .installer:
            navigator.dialog = nil
            model.installGame(installer: program, displayName: name, kind: kind)
        }
    }
}
