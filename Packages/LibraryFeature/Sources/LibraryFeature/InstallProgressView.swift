import SwiftUI

struct InstallDialog: View {
    @Environment(AppModel.self) private var model
    let progress: AppModel.InstallProgress
    @State private var chosen: URL?
    @State private var isChoosingFile = false

    var body: some View {
        GlassDialog(title: "Installing \(progress.displayName)", buttons: buttons) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    GlassIconView(.setup)
                    Text(progress.displayName).font(Glass.heading(16))
                }
                stage
            }
            .padding(EdgeInsets(top: 16, leading: 12, bottom: 12, trailing: 12))
        }
        .fileImporter(isPresented: $isChoosingFile, allowedContentTypes: [AddGameDialog.windowsProgram]) {
            if case .success(let url) = $0 {
                add(url)
            }
        }
        .fileDialogDefaultDirectory(driveC)
    }

    @ViewBuilder
    private var stage: some View {
        switch progress.stage {
        case .downloading:
            busy("Downloading the installer…")
        case .settingUp:
            busy("Setting up a new Windows environment…")
        case .unpacking:
            busy("Unpacking the installer’s files. Large ones can take a minute or two.")
        case .installing:
            busy("The installer is running. Follow its steps in its own window.")
        case .choosingProgram(let candidates, _):
            Text(
                candidates.isEmpty
                    ? "No new program was found. Choose the \(progress.kind.noun)’s program."
                    : "Which program starts the \(progress.kind.noun)?"
            )
            .font(Glass.bold)
            if !candidates.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(candidates, id: \.self) { candidate in
                        GlassChoice(
                            label: candidate.lastPathComponent, isSelected: chosen == candidate, isMonospaced: true
                        ) {
                            chosen = candidate
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
            }
        case .failed(let message):
            GlassNotice(tone: .error) { Text(message) }
        }
    }

    private func busy(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(text).fixedSize(horizontal: false, vertical: true)
            StripedProgress()
        }
    }

    private var buttons: [GlassDialogButton] {
        let cancel = { Task { await model.cancelInstall() } }
        switch progress.stage {
        case .choosingProgram:
            return [
                GlassDialogButton(label: "Cancel and Remove", role: .destructive) { _ = cancel() },
                GlassDialogButton(label: "Choose Another File…") { isChoosingFile = true },
                GlassDialogButton(label: progress.kind.addTitle, isPrimary: true, isEnabled: chosen != nil) {
                    add(chosen)
                },
            ]
        case .failed:
            return [GlassDialogButton(label: "Close", isPrimary: true) { _ = cancel() }]
        default:
            return [GlassDialogButton(label: "Cancel Installation", role: .destructive) { _ = cancel() }]
        }
    }

    private var driveC: URL? {
        if case .choosingProgram(_, let driveC) = progress.stage {
            return driveC
        }
        return nil
    }

    private func add(_ program: URL?) {
        if let program {
            Task { await model.finishInstall(choosing: program) }
        }
    }
}
