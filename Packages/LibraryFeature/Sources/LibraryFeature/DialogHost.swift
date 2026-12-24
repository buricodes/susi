import CoreModels
import SwiftUI

struct DialogHost: View {
    @Environment(AppModel.self) private var model
    @Environment(Navigator.self) private var navigator
    @State private var installingGame: GameID?

    var body: some View {
        ZStack {
            if hasDialog {
                Color(hex: 0x2E2D28).opacity(0.28).contentShape(Rectangle()).transition(.opacity)
                dialog.transition(Glass.appear)
            }
        }
        .animation(Glass.motion, value: hasDialog)
        .onChange(of: model.installProgress?.gameID) { previous, current in
            if let current {
                installingGame = current
            } else if let finished = previous ?? installingGame,
                let entry = model.entries.first(where: { $0.id == finished })
            {
                installingGame = nil
                navigator.open(finished, kind: entry.kind)
            }
        }
    }

    private var hasDialog: Bool {
        model.installProgress != nil || model.problem != nil || navigator.dialog != nil || model.isShowingWelcome
    }

    @ViewBuilder
    private var dialog: some View {
        if let progress = model.installProgress {
            InstallDialog(progress: progress)
        } else if let problem = model.problem {
            GlassDialog(
                title: "Susi", width: 420,
                buttons: [GlassDialogButton(label: "OK", isPrimary: true) { model.dismissProblem() }]
            ) { DialogMessage(icon: .largeError, headline: "Something went wrong", text: problem) }
        } else if let current = navigator.dialog {
            navigatorDialog(current)
        } else if model.isShowingWelcome {
            WelcomeDialog()
        }
    }

    @ViewBuilder
    private func navigatorDialog(_ current: Navigator.Dialog) -> some View {
        switch current {
        case .add(let kind): AddGameDialog(kind: kind)
        case .setUp(let client): ClientSetupDialog(client: client)
        case .remove(let removal): RemoveDialog(removal: removal)
        case .restore(let request): RestoreDialog(request: request)
        case .repair(let game): RepairDialog(game: game)
        }
    }
}
