import SwiftUI

struct InstallStatus: Equatable {
    let title: String
    let detail: String
    let state: String
    let kind: GameActivity.Kind

    static func all(at stage: AppModel.InstallProgress.Stage, kind: ProgramKind) -> [InstallStatus] {
        let done = (state: "Ready", kind: GameActivity.Kind.running)
        let next = (state: "Next", kind: GameActivity.Kind.ended)
        let states: [(state: String, kind: GameActivity.Kind)] =
            switch stage {
            case .downloading, .settingUp: [("Working", .busy), next, next]
            case .unpacking: [done, ("Unpacking", .busy), next]
            case .installing: [done, ("Waiting for the installer", .busy), next]
            case .choosingProgram: [done, ("Done", .running), ("Your choice", .busy)]
            case .failed: []
            }
        let titles = [
            ("Windows environment", "A clean one, just for this \(kind.noun)"),
            ("Installer", "Follow the steps it shows"),
            (kind == .app ? "Add to Apps" : "Add to Developer", "Susi does this by itself"),
        ]
        return zip(titles, states).map {
            InstallStatus(title: $0.0, detail: $0.1, state: $1.state, kind: $1.kind)
        }
    }
}

private struct InstallHeadline {
    let title: String
    let explanation: String
    let kind: GameActivity.Kind
}

struct InstallingStep: View {
    @Environment(AppModel.self) private var model
    let progress: AppModel.InstallProgress
    let installer: URL
    @State private var chosen: URL?
    @State private var isChoosingFile = false
    @State private var isCancelling = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ProgramHero(showsBack: false) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        StatusDot(kind: headline.kind)
                        Text(headline.title).foregroundStyle(Glass.colour(of: headline.kind))
                    }
                    Text(progress.displayName).font(ProgramHeroSize.title).lineLimit(2).minimumScaleFactor(0.6)
                    Text(headline.explanation).font(.system(size: 14)).lineSpacing(3)
                        .foregroundStyle(Glass.ink.opacity(0.86)).fixedSize(horizontal: false, vertical: true)
                    if headline.kind == .busy, candidates == nil {
                        StripedProgress(height: 5, colour: Glass.ink).frame(width: 280)
                    }
                    buttons
                }
            } picture: {
                ProgramPicture(program: installer)
            } glow: {
                ProgramGlow(program: installer)
            }
            Group {
                if let candidates, !candidates.isEmpty {
                    GlassGroup(title: "Which program starts the \(progress.kind.noun)?") {
                        ProgramChoices(candidates: candidates, chosen: $chosen)
                    }
                } else if candidates == nil, headline.kind != .bad {
                    GlassGroup(title: "Progress") {
                        ForEach(InstallStatus.all(at: progress.stage, kind: progress.kind), id: \.title, content: row)
                    }
                }
            }
            .padding(Glass.pageInsets.belowHero)
        }
        .chooseInstalledProgram(isPresented: $isChoosingFile, stage: progress.stage, onChoose: add)
    }

    private var candidates: [URL]? {
        if case .choosingProgram(let candidates, _) = progress.stage { candidates } else { nil }
    }

    private var headline: InstallHeadline {
        switch progress.stage {
        case .downloading, .settingUp:
            InstallHeadline(title: "Installing", explanation: "Setting up a new Windows environment.", kind: .busy)
        case .unpacking:
            InstallHeadline(
                title: "Installing",
                explanation: "Unpacking the installer’s files. Large ones can take a minute or two.", kind: .busy)
        case .installing:
            InstallHeadline(
                title: "Installing", explanation: "If a setup window opens, finish its steps there.", kind: .busy)
        case .choosingProgram(let candidates, _):
            InstallHeadline(
                title: "Installed",
                explanation: candidates.isEmpty
                    ? "No new program was found. Choose the \(progress.kind.noun)’s program."
                    : "One choice left, just below.", kind: .running)
        case .failed(let message):
            InstallHeadline(title: "Not installed", explanation: message, kind: .bad)
        }
    }

    private var buttons: some View {
        HStack(spacing: 18) {
            if let candidates {
                if !candidates.isEmpty {
                    Button(progress.kind.addTitle) { chosen.map(add) }
                        .buttonStyle(GlassButtonStyle(isPrimary: true, height: 44)).disabled(chosen == nil)
                        .keyboardShortcut(.defaultAction)
                }
                Button("Choose File…") { isChoosingFile = true }
                    .buttonStyle(GlassButtonStyle(isPrimary: candidates.isEmpty, height: 44))
                Button("Cancel and Remove", role: .destructive, action: cancel).buttonStyle(QuietButtonStyle())
            } else if headline.kind == .bad {
                Button("Go Back", action: cancel).buttonStyle(GlassButtonStyle(isPrimary: true, height: 44))
                    .keyboardShortcut(.defaultAction)
            } else {
                Button(isCancelling ? "Cancelling…" : "Cancel", action: cancel).buttonStyle(QuietButtonStyle())
                    .disabled(isCancelling)
            }
        }
    }

    private func row(_ status: InstallStatus) -> some View {
        GlassRow(title: status.title, detail: status.detail) {
            HStack(spacing: 8) {
                StatusDot(kind: status.kind)
                Text(status.state)
            }
        }
    }

    private func cancel() {
        isCancelling = true
        Task { await model.cancelInstall() }
    }

    private func add(_ program: URL) {
        Task { await model.finishInstall(choosing: program) }
    }
}

struct ProgramChoices: View {
    let candidates: [URL]
    @Binding var chosen: URL?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(candidates, id: \.self) { candidate in
                GlassChoice(label: candidate.lastPathComponent, isSelected: chosen == candidate, isMonospaced: true) {
                    chosen = candidate
                }
            }
        }
    }
}

extension View {
    func chooseInstalledProgram(
        isPresented: Binding<Bool>, stage: AppModel.InstallProgress.Stage, onChoose: @escaping (URL) -> Void
    ) -> some View {
        fileImporter(isPresented: isPresented, allowedContentTypes: [.windowsProgram]) {
            if case .success(let program) = $0 {
                onChoose(program)
            }
        }
        .fileDialogDefaultDirectory(stage.driveC)
    }
}

extension AppModel.InstallProgress.Stage {
    var driveC: URL? {
        if case .choosingProgram(_, let driveC) = self { driveC } else { nil }
    }
}
