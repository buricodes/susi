import LaunchKit
import SwiftUI
import UniformTypeIdentifiers

struct AddProgramPage: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let kind: ProgramKind

    var body: some View {
        ScrollView {
            Group {
                if let progress = model.installProgress, let installer = progress.installer {
                    InstallingStep(progress: progress, installer: installer)
                } else if let file = navigator.adding?.file {
                    CheckProgramStep(file: file, kind: kind).id(file)
                } else {
                    ChooseProgramStep(kind: kind)
                }
            }
            .transition(.opacity)
        }
        .scrollIndicators(.hidden)
        .animation(Glass.motion, value: navigator.adding)
        .animation(Glass.motion, value: model.installProgress)
    }
}

extension UTType {
    static let windowsProgram = UTType(filenameExtension: "exe") ?? .data
    static let windowsInstallerPackage = UTType(filenameExtension: WindowsInstallerPackage.fileExtension) ?? .data
}

private struct ChooseProgramStep: View {
    let kind: ProgramKind

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            AddProgramHero(kind: kind)
            DownloadsGroup().padding(Glass.pageInsets.belowHero)
        }
    }
}

struct AddProgramHero: View {
    @Environment(Navigator.self) private var navigator
    let kind: ProgramKind
    var showsBack = true
    @State private var isChoosingFile = false
    @State private var isPointingAtArt = false

    var body: some View {
        ProgramHero(showsBack: showsBack) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Add a\nWindows \(kind.noun)").font(ProgramHeroSize.title)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Drop its file anywhere in this window, or choose it yourself.")
                    .font(.system(size: 14)).lineSpacing(3).foregroundStyle(Glass.ink.opacity(0.86))
                    .frame(maxWidth: 270, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                Button("Choose File…") { isChoosingFile = true }
                    .buttonStyle(GlassButtonStyle(isPrimary: true, height: 44))
                    .keyboardShortcut("n")
            }
        } picture: {
            WindowArt(isClosed: navigator.isDroppingFile || isPointingAtArt)
                .onHover { isPointingAtArt = $0 }
        } glow: {
            WindowGlow()
        }
        .fileImporter(
            isPresented: $isChoosingFile, allowedContentTypes: [.windowsProgram, .windowsInstallerPackage]
        ) {
            if case .success(let file) = $0 {
                navigator.choose(file)
            }
        }
    }
}

struct DownloadsGroup: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @State private var downloads: [DownloadedProgram] = []

    var body: some View {
        VStack(spacing: 0) {
            if !downloads.isEmpty {
                GlassGroup(title: "In your Downloads") {
                    VStack(spacing: 12) {
                        ForEach(downloads, content: row)
                    }
                }
            }
        }
        .task { downloads = await model.downloadedPrograms() }
    }

    private func row(_ program: DownloadedProgram) -> some View {
        let size = program.bytes.formatted(.byteCount(style: .file))
        return HStack(spacing: 14) {
            GameIconView(program: program.file, size: 36)
            GlassRow(
                title: program.name,
                detail: "\(program.file.lastPathComponent), \(size), \(program.addedAt.namedDay)"
            ) {
                Button("Add") { navigator.choose(program.file) }.buttonStyle(QuietButtonStyle())
                    .accessibilityLabel("Add \(program.name)")
            }
        }
    }
}

private struct CheckProgramStep: View {
    static let thirtyTwoBitWarning = "This is a 32 bit program. 32 bit programs often crash or hang in Wine on macOS."

    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    let file: URL
    let kind: ProgramKind
    @State private var name = ""
    @State private var info: WindowsExecutableInfo?
    @State private var isInstaller = true
    @State private var isAdding = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ProgramHero {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        StatusDot(kind: .ready)
                        Text(isInstaller ? "Ready to install" : "Ready to add")
                    }
                    nameField
                    HStack(spacing: 18) {
                        Button(isInstaller ? "Install" : kind.addTitle) { submit() }
                            .buttonStyle(GlassButtonStyle(isPrimary: true, height: 44))
                            .keyboardShortcut(.defaultAction)
                            .disabled(!canSubmit)
                        Button("Choose Another") { navigator.startAdding(kind) }
                            .buttonStyle(QuietButtonStyle())
                    }
                }
            } picture: {
                ProgramPicture(program: file)
            } glow: {
                ProgramGlow(program: file)
            }
            VStack(alignment: .leading, spacing: 20) {
                GlassDivider()
                StatStrip(stats: stats)
                GlassDivider()
                if !isInstaller, info?.architecture == .x86 {
                    GlassNotice(tone: .warning) { Text(Self.thirtyTwoBitWarning) }
                }
                GlassRow(title: "Its own Windows environment", detail: "Kept apart from your games.") { EmptyView() }
                if file.pathExtension.lowercased() != WindowsInstallerPackage.fileExtension {
                    guessRow
                }
            }
            .padding(Glass.pageInsets.belowHero)
        }
        .task {
            let details = await model.inspect(file)
            info = details
            isInstaller = details.isInstaller
            name = details.suggestedName
        }
    }

    private var nameField: some View {
        TextField("Name", text: $name, prompt: Text(kind == .app ? "App name" : "Game name"))
            .textFieldStyle(.plain).font(ProgramHeroSize.title).lineLimit(1)
            .padding(.horizontal, 14).padding(.vertical, 6)
            .frame(width: ProgramHeroSize.nameWidth)
            .glassInset(fill: Glass.raised, cornerRadius: 16)
            .padding(.leading, -14)
            .accessibilityLabel("Name")
    }

    private var guessRow: some View {
        GlassRow(
            title: isInstaller ? "This looks like an installer" : "This looks like the \(kind.noun) itself",
            detail: isInstaller
                ? "If it is the \(kind.noun) itself, add it without installing."
                : "If it is an installer, run it first."
        ) {
            Button(isInstaller ? "Add Without Installing" : "Run as Installer") { isInstaller.toggle() }
                .buttonStyle(QuietButtonStyle())
        }
    }

    private var stats: [Stat] {
        [
            Stat(title: "File", value: isInstaller ? "Installer" : "Program", detail: file.lastPathComponent),
            info?.bytes.map {
                Stat(
                    title: "Size", value: $0.formatted(.byteCount(style: .file)),
                    detail: isInstaller ? "More once installed" : nil)
            },
            Stat(title: "Wine", value: model.defaultRuntimeName ?? "None", detail: "Your usual one"),
        ].compactMap { $0 }
    }

    private var canSubmit: Bool {
        info != nil && !isAdding && !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func submit() {
        guard !isInstaller else {
            model.installGame(installer: file, displayName: name, kind: kind)
            return
        }
        isAdding = true
        Task {
            if let entry = await model.addGame(executable: file, displayName: name, kind: kind) {
                navigator.openAdded(entry.id, kind: kind)
            }
            isAdding = false
        }
    }
}
