import CoreModels
import SwiftUI
import UpdateKit

struct DialogHost: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator

    var body: some View {
        ZStack {
            if hasDialog {
                Color(hex: 0x2E2D28).opacity(0.28).contentShape(Rectangle()).transition(.opacity)
                dialog.transition(Glass.appear)
            }
        }
        .animation(Glass.motion, value: hasDialog)
        .onChange(of: model.installProgress) { previous, current in
            guard current == nil, let previous, let entry = model.entries.first(where: { $0.id == previous.gameID })
            else {
                return
            }
            if previous.installer == nil {
                navigator.open(entry.id, kind: entry.kind)
            } else if navigator.section == entry.kind.section, navigator.openGame == nil {
                navigator.openAdded(entry.id, kind: entry.kind)
            }
        }
    }

    private var setupProgress: AppModel.InstallProgress? {
        model.installProgress.flatMap { $0.installer == nil ? $0 : nil }
    }

    private var shownUpdate: AppUpdate? {
        model.updates.isShowingDetails && !model.isShowingWelcome ? model.updates.available : nil
    }

    private var hasDialog: Bool {
        setupProgress != nil || model.problem != nil || navigator.dialog != nil || shownUpdate != nil
    }

    @ViewBuilder
    private var dialog: some View {
        if let progress = setupProgress {
            InstallDialog(progress: progress)
        } else if let problem = model.problem {
            GlassDialog(
                title: "Susi", width: 420,
                buttons: [GlassDialogButton(label: "OK", isPrimary: true) { model.dismissProblem() }]
            ) { DialogMessage(icon: .largeError, headline: "Something went wrong", text: problem) }
        } else if let current = navigator.dialog {
            navigatorDialog(current)
        } else if let shownUpdate {
            UpdateDialog(update: shownUpdate)
        }
    }

    @ViewBuilder
    private func navigatorDialog(_ current: Navigator.Dialog) -> some View {
        switch current {
        case .setUp(let client): ClientSetupDialog(client: client)
        case .remove(let removal): RemoveDialog(removal: removal)
        case .restore(let request): RestoreDialog(request: request)
        case .repair(let game): RepairDialog(game: game)
        case .report(let game): ReportDialog(game: game)
        case .ask(let game): AskDialog(game: game, remembered: model.settings.assistant)
        case .review: ReviewDialog()
        }
    }
}
